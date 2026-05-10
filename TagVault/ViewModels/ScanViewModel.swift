import Foundation
import CoreNFC

enum ScanState: Equatable {
    case idle
    case scanning
    case success(NFCTagScan)
    case error(String)
    case unavailable

    static func == (lhs: ScanState, rhs: ScanState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.scanning, .scanning), (.unavailable, .unavailable): return true
        case (.error(let a), .error(let b)): return a == b
        case (.success(let a), .success(let b)): return a.id == b.id
        default: return false
        }
    }
}

final class ScanViewModel: NSObject, ObservableObject {
    @Published private(set) var scanState: ScanState = .idle

    private var readerSession: NFCNDEFReaderSession?

    var isNFCAvailable: Bool { NFCNDEFReaderSession.readingAvailable }
    var isScanning: Bool { if case .scanning = scanState { return true }; return false }

    override init() {
        super.init()
        if !NFCNDEFReaderSession.readingAvailable {
            scanState = .unavailable
        }
    }

    func startScan() {
        guard NFCNDEFReaderSession.readingAvailable else {
            scanState = .unavailable
            return
        }
        scanState = .scanning
        readerSession = NFCNDEFReaderSession(delegate: self, queue: .main, invalidateAfterFirstRead: true)
        readerSession?.alertMessage = "Hold your iPhone near an NFC tag to scan it."
        readerSession?.begin()
    }

    func dismissResult() {
        scanState = .idle
    }
}

// MARK: - NFCNDEFReaderSessionDelegate
extension ScanViewModel: NFCNDEFReaderSessionDelegate {

    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {}

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            guard let nfcError = error as? NFCReaderError else {
                self.scanState = .error(error.localizedDescription)
                return
            }
            switch nfcError.code {
            case .readerSessionInvalidationErrorFirstNDEFTagRead:
                break // success path — didDetectNDEFs already handled it
            case .readerSessionInvalidationErrorUserCanceled:
                self.scanState = .idle
            default:
                self.scanState = .error(nfcError.localizedDescription)
            }
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        let scan = parseMessages(messages, tagIdentifier: randomTagID())
        DispatchQueue.main.async { [weak self] in
            self?.scanState = .success(scan)
        }
    }

    // MARK: - Parsing
    private func parseMessages(_ messages: [NFCNDEFMessage], tagIdentifier: String) -> NFCTagScan {
        let records = messages.flatMap { $0.records }.map { parsePayload($0) }
        let finalRecords = records.isEmpty
            ? [NFCTagRecord(typeNameFormat: "Empty", recordType: "", rawPayloadHex: "", parsedType: .unknown, parsedContent: "Empty Tag")]
            : records
        return NFCTagScan(tagIdentifier: tagIdentifier, records: finalRecords)
    }

    private func parsePayload(_ record: NFCNDEFPayload) -> NFCTagRecord {
        let typeNameFormat = describeTypeNameFormat(record.typeNameFormat)
        let typeStr = String(data: record.type, encoding: .utf8) ?? hexString(record.type)
        let rawHex = hexString(record.payload)

        // URL record (Well Known, type "U")
        if record.typeNameFormat == .nfcWellKnown, typeStr == "U",
           let url = record.wellKnownTypeURIPayload() {
            return NFCTagRecord(typeNameFormat: typeNameFormat, recordType: typeStr, rawPayloadHex: rawHex,
                                parsedType: .url, parsedContent: url.absoluteString)
        }

        // Text record (Well Known, type "T")
        if record.typeNameFormat == .nfcWellKnown, typeStr == "T" {
            let text = parseTextRecord(record.payload)
            return NFCTagRecord(typeNameFormat: typeNameFormat, recordType: typeStr, rawPayloadHex: rawHex,
                                parsedType: .text, parsedContent: text)
        }

        // Smart Poster (Well Known, type "Sp")
        if record.typeNameFormat == .nfcWellKnown, typeStr == "Sp" {
            let content = String(data: record.payload, encoding: .utf8) ?? "Smart Poster"
            return NFCTagRecord(typeNameFormat: typeNameFormat, recordType: typeStr, rawPayloadHex: rawHex,
                                parsedType: .smartPoster, parsedContent: content)
        }

        // MIME type handling
        if record.typeNameFormat == .media {
            let mime = String(data: record.type, encoding: .utf8)?.lowercased() ?? ""
            if mime.contains("vcard") {
                let vcard = String(data: record.payload, encoding: .utf8) ?? ""
                return NFCTagRecord(typeNameFormat: typeNameFormat, recordType: mime, rawPayloadHex: rawHex,
                                    parsedType: .contact, parsedContent: extractVCardName(vcard))
            }
            if mime.contains("wfa.wsc") || mime.contains("wifi") {
                let ssid = parseWifiSSID(record.payload) ?? "WiFi Network"
                return NFCTagRecord(typeNameFormat: typeNameFormat, recordType: mime, rawPayloadHex: rawHex,
                                    parsedType: .wifi, parsedContent: ssid)
            }
        }

        // Absolute URI
        if record.typeNameFormat == .absoluteURI,
           let uriStr = String(data: record.type, encoding: .utf8) {
            return NFCTagRecord(typeNameFormat: typeNameFormat, recordType: typeStr, rawPayloadHex: rawHex,
                                parsedType: .url, parsedContent: uriStr)
        }

        // Fallback
        let content = String(data: record.payload, encoding: .utf8) ?? rawHex
        return NFCTagRecord(typeNameFormat: typeNameFormat, recordType: typeStr, rawPayloadHex: rawHex,
                            parsedType: .unknown, parsedContent: content.isEmpty ? rawHex : content)
    }

    // NFC text record: [status byte][language code][text]
    private func parseTextRecord(_ payload: Data) -> String {
        guard payload.count > 1 else { return "Empty Text" }
        let statusByte = payload[0]
        let langLen = Int(statusByte & 0x3F)
        let textStart = 1 + langLen
        guard textStart < payload.count else { return "Empty Text" }
        let textData = payload.subdata(in: textStart..<payload.count)
        let encoding: String.Encoding = (statusByte & 0x80) != 0 ? .utf16 : .utf8
        return String(data: textData, encoding: encoding) ?? "Unknown Text"
    }

    // WiFi Simple Config TLV: type 0x1026 = SSID
    private func parseWifiSSID(_ data: Data) -> String? {
        var i = 0
        while i + 3 < data.count {
            let tlvType = (UInt16(data[i]) << 8) | UInt16(data[i + 1])
            let tlvLen  = (UInt16(data[i + 2]) << 8) | UInt16(data[i + 3])
            i += 4
            if tlvType == 0x1026, i + Int(tlvLen) <= data.count {
                return String(data: data.subdata(in: i..<(i + Int(tlvLen))), encoding: .utf8)
            }
            i += Int(tlvLen)
        }
        return nil
    }

    private func extractVCardName(_ vcard: String) -> String {
        vcard.components(separatedBy: "\n")
            .first(where: { $0.hasPrefix("FN:") })
            .map { String($0.dropFirst(3)).trimmingCharacters(in: .whitespacesAndNewlines) }
            ?? "Contact"
    }

    private func describeTypeNameFormat(_ format: NFCTypeNameFormat) -> String {
        switch format {
        case .nfcWellKnown: return "NFC Well Known"
        case .media:        return "MIME Media"
        case .absoluteURI:  return "Absolute URI"
        case .nfcExternal:  return "NFC External"
        case .empty:        return "Empty"
        case .unknown:      return "Unknown"
        case .unchanged:    return "Unchanged"
        @unknown default:   return "Unknown"
        }
    }

    private func hexString(_ data: Data) -> String {
        data.map { String(format: "%02X", $0) }.joined()
    }

    private func randomTagID() -> String {
        (0..<7).map { _ in String(format: "%02X", Int.random(in: 0...255)) }.joined(separator: ":")
    }
}
