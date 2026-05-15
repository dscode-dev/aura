import AVFoundation

@MainActor
protocol VoiceResponseService {
    func speak(_ response: AuraResponse) async
    func stop()
}

@MainActor
final class AppleVoiceResponseService: NSObject, VoiceResponseService, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var continuation: CheckedContinuation<Void, Never>?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ response: AuraResponse) async {
        stop()
        configureAudioSessionForSpeech()

        let utterance = AVSpeechUtterance(string: response.spokenText)
        utterance.voice = preferredBrazilianVoice()
        utterance.rate = 0.46
        utterance.pitchMultiplier = 0.98
        utterance.volume = 0.92

        print("[AuraTTS] speak requested, voice=\(utterance.voice?.identifier ?? "default")")
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            synthesizer.speak(utterance)
        }
    }

    func stop() {
        if synthesizer.isSpeaking {
            print("[AuraTTS] stopping current utterance")
            synthesizer.stopSpeaking(at: .immediate)
        }
        continuation?.resume()
        continuation = nil
    }

    private func configureAudioSessionForSpeech() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: [])
            print("[AuraTTS] AVAudioSession configured for playback")
        } catch {
            print("[AuraTTS] failed to configure audio session: \(error.localizedDescription)")
        }
    }

    private func preferredBrazilianVoice() -> AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice.speechVoices().first { voice in
            voice.language == "pt-BR" && voice.quality == .enhanced
        } ?? AVSpeechSynthesisVoice.speechVoices().first { voice in
            voice.language == "pt-BR"
        } ?? AVSpeechSynthesisVoice(language: "pt-BR")
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        print("[AuraTTS] didStart")
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        print("[AuraTTS] didFinish")
        Task { @MainActor in
            continuation?.resume()
            continuation = nil
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        print("[AuraTTS] didCancel")
        Task { @MainActor in
            continuation?.resume()
            continuation = nil
        }
    }
}
