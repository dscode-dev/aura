import Foundation

protocol PerceptionService {
    var onSnapshot: ((AttentionSnapshot) -> Void)? { get set }

    func start() async throws
    func stop()
}
