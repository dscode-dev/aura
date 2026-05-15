import Foundation

@MainActor
final class AuraRuntime: ObservableObject {
    @Published private(set) var mode: AuraMode = .dormant
    @Published private(set) var attention: AttentionSnapshot = .idle
    @Published private(set) var transcript = ""
    @Published private(set) var response: AuraResponse?
    @Published private(set) var audioLevel: Double = 0
    @Published private(set) var errorMessage: String?

    private var perceptionService: PerceptionService
    private var speechService: SpeechListeningService
    private let intentInterpreter: IntentInterpreting
    private let searchService: SearchService
    private let voiceService: VoiceResponseService

    private var isActiveInteraction = false
    private var processingTask: Task<Void, Never>?
    private var wakeTranscript = ""

    init(
        perceptionService: PerceptionService = FaceCameraPerceptionService(),
        speechService: SpeechListeningService = AppleSpeechListeningService(),
        intentInterpreter: IntentInterpreting = DeterministicIntentInterpreter(),
        searchService: SearchService = DuckDuckGoInstantAnswerService(),
        voiceService: VoiceResponseService? = nil
    ) {
        self.perceptionService = perceptionService
        self.speechService = speechService
        self.intentInterpreter = intentInterpreter
        self.searchService = searchService
        self.voiceService = voiceService ?? AppleVoiceResponseService()
        bindServices()
    }

    func start() async {
        do {
            try await perceptionService.start()
            try await speechService.startPassiveListening()
            mode = .dormant
        } catch {
            errorMessage = error.localizedDescription
            mode = .dormant
        }
    }

    func stop() {
        perceptionService.stop()
        speechService.stop()
        voiceService.stop()
        processingTask?.cancel()
    }

    private func bindServices() {
        perceptionService.onSnapshot = { [weak self] snapshot in
            Task { @MainActor in
                self?.handle(snapshot: snapshot)
            }
        }

        speechService.onTranscript = { [weak self] update in
            Task { @MainActor in
                self?.handle(speech: update)
            }
        }

        speechService.onLevel = { [weak self] level in
            Task { @MainActor in
                self?.audioLevel = level
            }
        }
    }

    private func handle(snapshot: AttentionSnapshot) {
        attention = snapshot

        guard !isActiveInteraction, mode != .thinking, mode != .responding else { return }

        if snapshot.attentionDirected {
            mode = .perceiving
        } else if snapshot.faceDetected {
            mode = .dormant
        } else {
            mode = .dormant
        }
    }

    private func handle(speech update: SpeechRecognitionUpdate) {
        transcript = update.transcript

        guard attention.attentionDirected else { return }
        guard !isActiveInteraction else {
            scheduleProcessing(for: update.transcript)
            return
        }

        if containsWakePhrase(update.transcript) {
            isActiveInteraction = true
            response = nil
            wakeTranscript = update.transcript
            mode = .listening
            scheduleProcessing(for: update.transcript)
        }
    }

    private func containsWakePhrase(_ text: String) -> Bool {
        text.range(of: #"\baura\b"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private func scheduleProcessing(for transcript: String) {
        wakeTranscript = transcript
        processingTask?.cancel()
        processingTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            await self?.processCurrentIntent()
        }
    }

    private func processCurrentIntent() async {
        guard isActiveInteraction else { return }
        mode = .thinking

        let intent = intentInterpreter.interpret(transcript: wakeTranscript)

        do {
            let result = try await searchService.search(intent)
            let auraResponse = buildResponse(from: result, query: intent.query)
            response = auraResponse
            mode = .responding
            await voiceService.speak(auraResponse)
            resetToPassivePerception()
        } catch {
            let fallback = AuraResponse(
                spokenText: "I could not complete that search right now.",
                visibleText: error.localizedDescription,
                sourceURL: nil
            )
            response = fallback
            mode = .responding
            await voiceService.speak(fallback)
            resetToPassivePerception()
        }
    }

    private func buildResponse(from result: SearchResult, query: String) -> AuraResponse {
        let spoken = "\(result.title). \(result.summary)"
        let visible = result.summary
        return AuraResponse(spokenText: spoken, visibleText: visible, sourceURL: result.sourceURL)
    }

    private func resetToPassivePerception() {
        isActiveInteraction = false
        wakeTranscript = ""
        transcript = ""
        mode = attention.attentionDirected ? .perceiving : .dormant
    }
}
