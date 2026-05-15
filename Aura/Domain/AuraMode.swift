import Foundation

enum AuraMode: String, CaseIterable, Identifiable {
    case dormant = "Dormente"
    case perceiving = "Percebendo"
    case listening = "Ouvindo"
    case thinking = "Pensando"
    case responding = "Respondendo"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var systemLine: String {
        switch self {
        case .dormant:
            "Presenca em modo ambiente"
        case .perceiving:
            "Presenca percebida"
        case .listening:
            "Aura esta ouvindo"
        case .thinking:
            "Interpretando intencao"
        case .responding:
            "Resposta em andamento"
        }
    }
}
