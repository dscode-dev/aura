import Foundation

@MainActor
final class AuraRuntime: ObservableObject {
    @Published private(set) var mode: AuraMode = .dormant
    @Published private(set) var interactionState: AuraInteractionState = .passive
    @Published private(set) var attention: AttentionSnapshot = .idle
    @Published private(set) var transcript = ""
    @Published private(set) var response: AuraResponse?
    @Published private(set) var audioLevel: Double = 0
    @Published private(set) var errorMessage: String?
    @Published private(set) var conversationHistory: [ConversationTurn] = []
    @Published private(set) var activities: [ActivityEvent] = []
    @Published private(set) var categoryCounts: [SearchCategory: Int] = [:]
    @Published var perceptionSensitivity: Double = 0.58
    @Published var preferredModelName = "Apple Speech + Busca local-first"
    @Published var voiceProfile = "pt-BR natural"

    private var perceptionService: PerceptionService
    private var speechService: SpeechListeningService
    private let intentInterpreter: IntentInterpreting
    private let searchService: SearchService
    private let voiceService: VoiceResponseService

    private var silenceTask: Task<Void, Never>?
    private var returnTask: Task<Void, Never>?
    private var wakeTranscript = ""
    private var activeTranscript = ""
    private var lastValidPresenceTimestamp: Date?
    private let presenceValidationWindow: TimeInterval = 2.0
    private let silenceTimeout: TimeInterval = 2.4
    private let minimumCaptureDuration: TimeInterval = 1.2
    private let initialRequestTimeout: TimeInterval = 5.5
    private var sessionLockedAt: Date?
    private var isPerceptionRunning = false

    init(
        perceptionService: PerceptionService = FaceCameraPerceptionService(),
        speechService: SpeechListeningService? = nil,
        intentInterpreter: IntentInterpreting = DeterministicIntentInterpreter(),
        searchService: SearchService = DuckDuckGoInstantAnswerService(),
        voiceService: VoiceResponseService? = nil
    ) {
        self.perceptionService = perceptionService
        self.speechService = speechService ?? AppleSpeechListeningService()
        self.intentInterpreter = intentInterpreter
        self.searchService = searchService
        self.voiceService = voiceService ?? AppleVoiceResponseService()
        bindServices()
    }

    func start() async {
        do {
            try await perceptionService.start()
            isPerceptionRunning = true
            try await speechService.startPassiveListening()
            transition(to: .passive)
        } catch {
            errorMessage = error.localizedDescription
            transition(to: .passive)
        }
    }

    func stop() {
        perceptionService.stop()
        isPerceptionRunning = false
        speechService.stop()
        voiceService.stop()
        silenceTask?.cancel()
        returnTask?.cancel()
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
        var adjustedSnapshot = snapshot
        adjustedSnapshot.attentionDirected = snapshot.faceDetected && snapshot.confidence >= perceptionSensitivity
        attention = adjustedSnapshot

        if adjustedSnapshot.attentionDirected {
            lastValidPresenceTimestamp = adjustedSnapshot.timestamp
        }

        guard !interactionState.isSessionActive else {
            return
        }

        guard interactionState == .passive else { return }
        mode = adjustedSnapshot.attentionDirected ? .perceiving : .dormant
    }

    private func handle(speech update: SpeechRecognitionUpdate) {
        transcript = update.transcript

        if interactionState == .listening || interactionState == .sessionLocked {
            activeTranscript = update.transcript
            scheduleSilenceTimeout(for: update.transcript, isFinal: update.isFinal)
            return
        }

        guard interactionState == .passive else { return }

        if containsWakePhrase(update.transcript) {
            response = nil
            wakeTranscript = update.transcript
            validatePresenceAndLockSession(from: update.transcript)
        }
    }

    private func containsWakePhrase(_ text: String) -> Bool {
        text.range(of: #"\baura\b"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private func scheduleSilenceTimeout(for transcript: String, isFinal: Bool) {
        activeTranscript = transcript
        silenceTask?.cancel()

        let timeout = isFinal ? 0.65 : silenceTimeout
        silenceTask = Task { [weak self] in
            let nanoseconds = UInt64(timeout * 1_000_000_000)
            try? await Task.sleep(nanoseconds: nanoseconds)
            await self?.processAfterSilenceIfReady()
        }
    }

    private func validatePresenceAndLockSession(from transcript: String) {
        transition(to: .validatingPresence)

        let now = Date()
        let hasRecentPresence = lastValidPresenceTimestamp.map { now.timeIntervalSince($0) <= presenceValidationWindow } ?? false
        let hasCurrentPresence = attention.faceDetected && attention.confidence >= max(0.35, perceptionSensitivity - 0.12)

        guard hasRecentPresence || hasCurrentPresence else {
            print("[AuraRuntime] wake phrase rejected: no recent valid presence")
            resetToPassivePerception(delay: 0.45)
            return
        }

        print("[AuraRuntime] session locked")
        sessionLockedAt = Date()
        activeTranscript = transcript
        transition(to: .sessionLocked)
        stopPerceptionForLockedSession()
        transition(to: .listening)
        scheduleSilenceTimeout(for: transcript, isFinal: false)
    }

    private func processAfterSilenceIfReady() async {
        guard interactionState == .listening || interactionState == .sessionLocked else { return }

        if let sessionLockedAt, Date().timeIntervalSince(sessionLockedAt) < minimumCaptureDuration {
            scheduleSilenceTimeout(for: activeTranscript, isFinal: false)
            return
        }

        let intentPreview = intentInterpreter.interpret(transcript: activeTranscript)
        guard intentPreview.isSearchable else {
            if let sessionLockedAt, Date().timeIntervalSince(sessionLockedAt) >= initialRequestTimeout {
                print("[AuraRuntime] session cancelled: silence timeout without request")
                resetToPassivePerception(delay: 0.15)
                return
            }

            print("[AuraRuntime] silence timeout ignored: request is still too short")
            scheduleSilenceTimeout(for: activeTranscript, isFinal: false)
            return
        }

        await processCurrentIntent()
    }

    private func processCurrentIntent() async {
        guard interactionState == .listening || interactionState == .sessionLocked else { return }
        silenceTask?.cancel()
        transition(to: .processing)

        let intent = resolveContinuity(for: intentInterpreter.interpret(transcript: activeTranscript))

        do {
            let result = try await searchService.search(intent)
            let auraResponse = buildResponse(from: result, query: intent.query)
            response = auraResponse
            recordCompletedTurn(query: intent.query, response: auraResponse)
            transition(to: .responding)
            speechService.stop()
            await voiceService.speak(auraResponse)
            transition(to: .completed)
            resetToPassivePerception()
        } catch {
            let fallback = AuraResponse(
                spokenText: "Nao consegui concluir essa busca agora.",
                visibleText: error.localizedDescription,
                sourceURL: nil,
                query: intent.query,
                category: intent.category
            )
            response = fallback
            recordFailedTurn(query: intent.query, response: fallback)
            transition(to: .responding)
            speechService.stop()
            await voiceService.speak(fallback)
            transition(to: .completed)
            resetToPassivePerception()
        }
    }

    private func buildResponse(from result: SearchResult, query: String) -> AuraResponse {
        let lead = naturalLead(for: result.category)
        let spoken = "\(lead) \(result.title). \(result.summary)"
        let visible = "\(lead) \(result.summary)"
        return AuraResponse(
            spokenText: spoken,
            visibleText: visible,
            sourceURL: result.sourceURL,
            query: query,
            category: result.category
        )
    }

    private func naturalLead(for category: SearchCategory) -> String {
        switch category {
        case .artigos:
            "Encontrei um recorte util em artigos:"
        case .tecnologia:
            "Pelo contexto de tecnologia,"
        case .estudos:
            "O resumo mais relevante que encontrei em estudos e:"
        case .geral:
            "Encontrei isto:"
        }
    }

    private func resolveContinuity(for intent: SearchIntent) -> SearchIntent {
        guard let lastTurn = conversationHistory.first else { return intent }
        let normalized = intent.query.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
        let needsContext = normalized.contains("isso") || normalized.contains("esse assunto") || normalized.contains("essa ideia")
        guard needsContext else { return intent }

        return SearchIntent(
            rawTranscript: intent.rawTranscript,
            query: "\(lastTurn.query) \(intent.query)",
            category: intent.category == .geral ? lastTurn.response.category : intent.category
        )
    }

    private func recordCompletedTurn(query: String, response: AuraResponse) {
        let turn = ConversationTurn(query: query, response: response, timestamp: Date())
        conversationHistory.insert(turn, at: 0)
        conversationHistory = Array(conversationHistory.prefix(8))

        activities.insert(
            ActivityEvent(
                title: query.isEmpty ? "Busca sem contexto" : query,
                detail: response.visibleText,
                category: response.category,
                status: .completed,
                timestamp: Date()
            ),
            at: 0
        )
        activities = Array(activities.prefix(24))
        categoryCounts[response.category, default: 0] += 1
    }

    private func recordFailedTurn(query: String, response: AuraResponse) {
        activities.insert(
            ActivityEvent(
                title: query.isEmpty ? "Busca interrompida" : query,
                detail: response.visibleText,
                category: response.category,
                status: .failed,
                timestamp: Date()
            ),
            at: 0
        )
        activities = Array(activities.prefix(24))
    }

    private func resetToPassivePerception(delay: TimeInterval = 0.65) {
        wakeTranscript = ""
        activeTranscript = ""
        transcript = ""
        sessionLockedAt = nil
        silenceTask?.cancel()
        returnTask?.cancel()
        returnTask = Task { [weak self] in
            let nanoseconds = UInt64(delay * 1_000_000_000)
            try? await Task.sleep(nanoseconds: nanoseconds)
            await self?.resumePassiveListening()
        }
    }

    private func resumePassiveListening() async {
        do {
            if !isPerceptionRunning {
                try await perceptionService.start()
                isPerceptionRunning = true
                print("[AuraRuntime] perception resumed for passive gate")
            }
            try await speechService.startPassiveListening()
        } catch {
            errorMessage = error.localizedDescription
        }
        transition(to: .passive)
        mode = attention.attentionDirected ? .perceiving : .dormant
    }

    private func stopPerceptionForLockedSession() {
        guard isPerceptionRunning else { return }
        perceptionService.stop()
        isPerceptionRunning = false
        print("[AuraRuntime] perception stopped while session is locked")
    }

    private func transition(to state: AuraInteractionState) {
        interactionState = state
        mode = mode(for: state)
        print("[AuraRuntime] state -> \(state.rawValue)")
    }

    private func mode(for state: AuraInteractionState) -> AuraMode {
        switch state {
        case .passive:
            return attention.attentionDirected ? .perceiving : .dormant
        case .validatingPresence:
            return .perceiving
        case .sessionLocked, .listening:
            return .listening
        case .processing:
            return .thinking
        case .responding:
            return .responding
        case .completed:
            return .dormant
        }
    }
}
