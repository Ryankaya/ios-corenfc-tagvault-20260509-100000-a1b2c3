import Foundation

enum WriteContentType: String, CaseIterable, Identifiable {
    case url  = "URL"
    case text = "Text"

    var id: String { rawValue }
    var systemImage: String {
        switch self {
        case .url:  return "link"
        case .text: return "text.cursor"
        }
    }
    var placeholder: String {
        switch self {
        case .url:  return "https://example.com"
        case .text: return "Enter text to write to the tag"
        }
    }
}

enum WriteState: Equatable {
    case idle
    case waitingForTag
    case writing
    case success
    case error(String)
    case unavailable
}
