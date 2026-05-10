import SwiftUI

enum NFCTagType: String, Codable, CaseIterable, Hashable {
    case url        = "URL"
    case text       = "Text"
    case contact    = "Contact"
    case wifi       = "WiFi"
    case smartPoster = "Smart Poster"
    case unknown    = "Unknown"

    var systemImage: String {
        switch self {
        case .url:         return "link.circle.fill"
        case .text:        return "text.bubble.fill"
        case .contact:     return "person.crop.circle.fill"
        case .wifi:        return "wifi.circle.fill"
        case .smartPoster: return "rectangle.stack.fill"
        case .unknown:     return "questionmark.circle.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .url:         return .blue
        case .text:        return .green
        case .contact:     return .purple
        case .wifi:        return .orange
        case .smartPoster: return .red
        case .unknown:     return .gray
        }
    }
}
