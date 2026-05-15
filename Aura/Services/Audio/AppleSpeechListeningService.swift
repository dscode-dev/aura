@preconcurrency import AVFoundation
import Speech

@MainActor
final class AppleSpeechListeningService: NSObject, SpeechListeningService {
    var onTranscript: ((SpeechRecognitionUpdate) -> Void)?
    var onLevel: ((Double) -> Void)?

    private let audioEngine = AVAudioEngine()
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "pt_BR"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var lastTranscript = ""
    private var hasInstalledTap = false
    private var isListening = false

    func startPassiveListening() async throws {
        guard !isListening else {
            print("[AuraAudio] passive listening already active")
            return
        }

        let speechAuthorized = await requestSpeechAuthorization()
        guard speechAuthorized else {
            throw AuraRuntimeError.permissionDenied("O reconhecimento de fala e necessario para detectar a chamada da Aura.")
        }

        let microphoneGranted = await AVAudioApplication.requestRecordPermission()
        guard microphoneGranted else {
            throw AuraRuntimeError.permissionDenied("O microfone e necessario para a escuta passiva.")
        }

        try configureAudioSession()
        try startRecognition()
    }

    func stop() {
        print("[AuraAudio] stopping recognition")
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil

        if hasInstalledTap {
            audioEngine.inputNode.removeTap(onBus: 0)
            hasInstalledTap = false
        }

        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.reset()
        isListening = false
        lastTranscript = ""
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
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP])
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        print("[AuraAudio] AVAudioSession configured for passive speech")
    }

    private func startRecognition() throws {
        guard let speechRecognizer, speechRecognizer.isAvailable else {
            throw AuraRuntimeError.unavailable("O reconhecimento de fala nao esta disponivel agora.")
        }

        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil

        if hasInstalledTap {
            audioEngine.inputNode.removeTap(onBus: 0)
            hasInstalledTap = false
        }
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.reset()
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .search
        request.contextualStrings = [
            "Aura",
            "pesquise",
            "procure",
            "busque",
            "tecnologia",
            "artigos",
            "estudos"
        ]
        if #available(iOS 16.0, *) {
            request.addsPunctuation = true
        }
        if speechRecognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        recognitionRequest = request
        lastTranscript = ""

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self else { return }
            guard !buffer.isEmptyForAura else { return }
            request.append(buffer)
            self.publishLevel(from: buffer)
        }
        hasInstalledTap = true

        audioEngine.prepare()
        try audioEngine.start()
        isListening = true
        print("[AuraAudio] AVAudioEngine started")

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
                    guard let self else { return }
                    try? await Task.sleep(nanoseconds: 250_000_000)
                    guard self.isListening else { return }
                    print("[AuraAudio] restarting recognition after final/error")
                    try? self.startRecognition()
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

private extension AVAudioPCMBuffer {
    var isEmptyForAura: Bool {
        guard frameLength > 0 else { return true }
        let buffers = audioBufferList.pointee.mBuffers
        return buffers.mDataByteSize == 0
    }
}
