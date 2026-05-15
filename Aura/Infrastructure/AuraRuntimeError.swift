import Foundation

enum AuraRuntimeError: LocalizedError {
    case permissionDenied(String)
    case unavailable(String)
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied(let message), .unavailable(let message), .failed(let message):
            message
        }
    }
}
