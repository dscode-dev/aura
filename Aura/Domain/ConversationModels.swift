import Foundation

struct ConversationTurn: Identifiable, Equatable {
    let id = UUID()
    var query: String
    var response: AuraResponse
    var timestamp: Date
}

struct ActivityEvent: Identifiable, Equatable {
    enum Status: String {
        case completed
        case failed

        var title: String {
            switch self {
            case .completed: "Concluido"
            case .failed: "Falhou"
            }
        }
    }

    let id = UUID()
    var title: String
    var detail: String
    var category: SearchCategory
    var status: Status
    var timestamp: Date
}
