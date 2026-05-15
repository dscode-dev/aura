import Foundation

enum AuraMode: String, CaseIterable, Identifiable {
    case dormant = "Dormant"
    case perceiving = "Perceiving"
    case listening = "Listening"
    case thinking = "Thinking"
    case responding = "Responding"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var systemLine: String {
        switch self {
        case .dormant:
            "Waiting for presence"
        case .perceiving:
            "Presence perceived"
        case .listening:
            "Aura is listening"
        case .thinking:
            "Interpreting intent"
        case .responding:
            "Response ready"
        }
    }
}
