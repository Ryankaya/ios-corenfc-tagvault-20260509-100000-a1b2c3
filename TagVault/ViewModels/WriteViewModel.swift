import Foundation
import CoreNFC

final class WriteViewModel: NSObject, ObservableObject {
    @Published var writeState: WriteState = .idle
    @Published var selectedType: WriteContentType = .url
    @Published var inputText: String = ""

    private var tagSession: NFCTagReaderSession?
    private var pendingMessage: NFCNDEFMessage?

    var isNFCAvailable: Bool { NFCNDEFReaderSession.readingAvailable }

    var inputIsValid: Bool {
        switch selectedType {
        case .url:
            guard let url = URL(string: inputText.trimmingCharacters(in: .whitespaces)) else { return false }
            return url.scheme != nil && url.host != nil
        case .text:
            return !inputText.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    func buildPayload() -> NFCNDEFPayload? {
        let trimmed = inputText.trimmingCharacters(in: .whitespaces)
        switch selectedType {
        case .url:
            guard let url = URL(string: trimmed) else { return nil }
            return NFCNDEFPayload.wellKnownTypeURIPayload(url: url)
        case .text:
            return NFCNDEFPayload.wellKnownTypeTextPayload(string: trimmed, locale: .current)
        }
    }

    func startWrite() {
        guard NFCNDEFReaderSession.readingAvailable else {
            writeState = .unavailable
            return
        }
        guard let payload = buildPayload() else {
            writeState = .error("Invalid input. Please check your URL or text.")
            return
        }
        pendingMessage = NFCNDEFMessage(records: [payload])
        writeState = .waitingForTag

        tagSession = NFCTagReaderSession(pollingOption: [.iso14443, .iso15693, .iso18092], delegate: self, queue: .main)
        tagSession?.alertMessage = "Hold your iPhone near a writable NFC tag."
        tagSession?.begin()
    }

    func reset() {
        writeState = .idle
        inputText = ""
    }
}

// MARK: - NFCTagReaderSessionDelegate
extension WriteViewModel: NFCTagReaderSessionDelegate {

    func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {
        DispatchQueue.main.async { self.writeState = .waitingForTag }
    }

    func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if let nfcErr = error as? NFCReaderError,
               nfcErr.code == .readerSessionInvalidationErrorUserCanceled {
                self.writeState = .idle
            } else if case .writing = self.writeState {
                // Already handled
            } else if case .success = self.writeState {
                // Already success
            } else {
                self.writeState = .error(error.localizedDescription)
            }
        }
    }

    func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        guard let tag = tags.first, let message = pendingMessage else {
            session.invalidate(errorMessage: "No tag found.")
            return
        }
        DispatchQueue.main.async { self.writeState = .writing }

        session.connect(to: tag) { [weak self] error in
            guard let self else { return }
            if let error {
                session.invalidate(errorMessage: "Connection failed: \(error.localizedDescription)")
                DispatchQueue.main.async { self.writeState = .error("Connection failed.") }
                return
            }
            self.writeNDEF(message, to: tag, session: session)
        }
    }

    private func writeNDEF(_ message: NFCNDEFMessage, to tag: NFCTag, session: NFCTagReaderSession) {
        let ndefTag = ndefTagFrom(tag)
        guard let ndefTag else {
            session.invalidate(errorMessage: "Tag does not support NDEF.")
            DispatchQueue.main.async { self.writeState = .error("Tag doesn't support NDEF.") }
            return
        }
        ndefTag.queryNDEFStatus { status, capacity, error in
            if let error {
                session.invalidate(errorMessage: error.localizedDescription)
                DispatchQueue.main.async { self.writeState = .error(error.localizedDescription) }
                return
            }
            guard status == .readWrite else {
                let reason = status == .readOnly ? "Tag is read-only." : "Tag is not NDEF formatted."
                session.invalidate(errorMessage: reason)
                DispatchQueue.main.async { self.writeState = .error(reason) }
                return
            }
            ndefTag.writeNDEF(message) { [weak self] writeError in
                if let writeError {
                    session.invalidate(errorMessage: writeError.localizedDescription)
                    DispatchQueue.main.async { self?.writeState = .error(writeError.localizedDescription) }
                } else {
                    session.alertMessage = "Write successful!"
                    session.invalidate()
                    DispatchQueue.main.async { self?.writeState = .success }
                }
            }
        }
    }

    // Extracts NFCNDEFTag from any NFCTag case
    private func ndefTagFrom(_ tag: NFCTag) -> (any NFCNDEFTag)? {
        switch tag {
        case .miFare(let t):   return t
        case .iso15693(let t): return t
        case .iso7816(let t):  return t
        case .feliCa(let t):   return t
        @unknown default:      return nil
        }
    }
}
