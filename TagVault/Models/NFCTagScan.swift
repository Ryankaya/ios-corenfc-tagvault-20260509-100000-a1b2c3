import Foundation

struct NFCTagScan: Identifiable, Codable, Hashable {
    let id: UUID
    let timestamp: Date
    let tagIdentifier: String
    let records: [NFCTagRecord]
    var isFavorite: Bool
    var customLabel: String?

    var primaryRecord: NFCTagRecord? { records.first }
    var primaryType: NFCTagType { primaryRecord?.parsedType ?? .unknown }
    var primaryContent: String { primaryRecord?.parsedContent ?? "Empty Tag" }
    var displayLabel: String { customLabel ?? primaryContent }

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        tagIdentifier: String,
        records: [NFCTagRecord],
        isFavorite: Bool = false,
        customLabel: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.tagIdentifier = tagIdentifier
        self.records = records
        self.isFavorite = isFavorite
        self.customLabel = customLabel
    }
}

// MARK: - Demo data
extension NFCTagScan {
    static let demo: [NFCTagScan] = [
        NFCTagScan(
            tagIdentifier: "04:A3:B2:C1:D0:E9:F8",
            records: [
                NFCTagRecord(
                    typeNameFormat: "NFC Well Known",
                    recordType: "U",
                    rawPayloadHex: "0068747470733a2f2f6170706c652e636f6d",
                    parsedType: .url,
                    parsedContent: "https://apple.com"
                )
            ]
        ),
        NFCTagScan(
            tagIdentifier: "04:12:34:56:78:90:AB",
            records: [
                NFCTagRecord(
                    typeNameFormat: "NFC Well Known",
                    recordType: "T",
                    rawPayloadHex: "656e48656c6c6f2c20546167566175",
                    parsedType: .text,
                    parsedContent: "Hello from TagVault!"
                )
            ],
            isFavorite: true,
            customLabel: "My Personal Tag"
        ),
        NFCTagScan(
            tagIdentifier: "04:FE:DC:BA:98:76:54",
            records: [
                NFCTagRecord(
                    typeNameFormat: "MIME Media",
                    recordType: "text/vcard",
                    rawPayloadHex: "424547494e3a5643415244",
                    parsedType: .contact,
                    parsedContent: "Jane Smith"
                )
            ]
        ),
        NFCTagScan(
            tagIdentifier: "04:AA:BB:CC:DD:EE:FF",
            records: [
                NFCTagRecord(
                    typeNameFormat: "MIME Media",
                    recordType: "application/vnd.wfa.wsc",
                    rawPayloadHex: "1000260002201001022a4865697426",
                    parsedType: .wifi,
                    parsedContent: "HomeNetwork_5G"
                )
            ]
        )
    ]
}
