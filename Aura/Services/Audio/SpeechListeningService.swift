import Foundation

struct SpeechRecognitionUpdate: Equatable {
    var transcript: String
    var isFinal: Bool
}

protocol SpeechListeningService {
    var onTranscript: ((SpeechRecognitionUpdate) -> Void)? { get set }
    var onLevel: ((Double) -> Void)? { get set }

    func startPassiveListening() async throws
    func stop()
}
