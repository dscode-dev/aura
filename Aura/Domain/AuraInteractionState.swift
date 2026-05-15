import Foundation

enum AuraInteractionState: String, CaseIterable, Identifiable {
    case passive
    case validatingPresence
    case sessionLocked
    case listening
    case processing
    case responding
    case completed

    var id: String { rawValue }

    // Compatibility for older presentation code; this is not a distinct state.
    static var capturingRequest: AuraInteractionState { .listening }

    var displayName: String {
        switch self {
        case .passive:
            "Aguardando \"Aura\""
        case .validatingPresence:
            "Validando presenca"
        case .sessionLocked:
            "Sessao ativa"
        case .listening:
            "Ouvindo solicitacao"
        case .processing:
            "Pensando"
        case .responding:
            "Respondendo"
        case .completed:
            "Concluido"
        }
    }

    var isSessionActive: Bool {
        switch self {
        case .sessionLocked, .listening, .processing, .responding:
            true
        case .passive, .validatingPresence, .completed:
            false
        }
    }
}
