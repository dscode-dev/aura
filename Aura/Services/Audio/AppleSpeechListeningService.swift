import AVFoundation
import Speech

final class AppleSpeechListeningService: NSObject, SpeechListeningService {
    var onTranscript: ((SpeechRecognitionUpdate) -> Void)?
    var onLevel: ((Double) -> Void)?

    private let audioEngine = AVAudioEngine()
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en_US"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var lastTranscript = ""

    func startPassiveListening() async throws {
        let speechAuthorized = await requestSpeechAuthorization()
        guard speechAuthorized else {
            throw AuraRuntimeError.permissionDenied("Speech recognition access is required for wake phrase detection.")
        }

        let microphoneGranted = await AVAudioApplication.requestRecordPermission()
        guard microphoneGranted else {
            throw AuraRuntimeError.permissionDenied("Microphone access is required for passive listening.")
        }

        try configureAudioSession()
        try startRecognition()
    }

    func stop() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil

        if audioEngine.isRunning {
            audioEngine.inputNode.removeTap(onBus: 0)
            audioEngine.stop()
        }
    }

    private func requestSpeechAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    private func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth])
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    private func startRecognition() throws {
        stop()

        guard let speechRecognizer, speechRecognizer.isAvailable else {
            throw AuraRuntimeError.unavailable("Speech recognizer is unavailable.")
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if speechRecognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        recognitionRequest = request
        lastTranscript = ""

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self else { return }
            request.append(buffer)
            self.publishLevel(from: buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        recognitionTask = speechRecognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }

            if let result {
                let transcript = result.bestTranscription.formattedString
                guard transcript != self.lastTranscript else { return }
                self.lastTranscript = transcript
                DispatchQueue.main.async { [onTranscript] in
                    onTranscript?(SpeechRecognitionUpdate(transcript: transcript, isFinal: result.isFinal))
                }
            }

            if error != nil || result?.isFinal == true {
                Task { [weak self] in
                    try? await Task.sleep(nanoseconds: 250_000_000)
                    try? self?.startRecognition()
                }
            }
        }
    }

    private func publishLevel(from buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return }

        var sum: Float = 0
        for frame in 0..<frameLength {
            sum += channelData[frame] * channelData[frame]
        }

        let rms = sqrt(sum / Float(frameLength))
        let normalized = min(1, max(0, Double(rms) * 18))
        DispatchQueue.main.async { [onLevel] in
            onLevel?(normalized)
        }
    }
}
