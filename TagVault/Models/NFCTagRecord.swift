import Foundation

struct NFCTagRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let typeNameFormat: String
    let recordType: String
    let rawPayloadHex: String
    let parsedType: NFCTagType
    let parsedContent: String

    init(
        id: UUID = UUID(),
        typeNameFormat: String,
        recordType: String,
        rawPayloadHex: String,
        parsedType: NFCTagType,
        parsedContent: String
    ) {
        self.id = id
        self.typeNameFormat = typeNameFormat
        self.recordType = recordType
        self.rawPayloadHex = rawPayloadHex
        self.parsedType = parsedType
        self.parsedContent = parsedContent
    }
}
