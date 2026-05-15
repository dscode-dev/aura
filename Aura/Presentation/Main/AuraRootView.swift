import SwiftUI

struct AuraRootView: View {
    @EnvironmentObject private var runtime: AuraRuntime
    @State private var isAuraFullscreen = false
    @State private var showsAmbientMenu = false

    var body: some View {
        GeometryReader { proxy in
            let isLandscape = proxy.size.width > proxy.size.height
            let safeInsets = proxy.safeAreaInsets

            ZStack {
                AuraBackdrop()

                if isAuraFullscreen {
                    AuraFullscreenEnvironment(
                        isPresented: $isAuraFullscreen,
                        size: proxy.size
                    )
                    .environmentObject(runtime)
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))
                } else {
                    AuraOperationalEnvironment(
                        isLandscape: isLandscape,
                        safeInsets: safeInsets,
                        showsAmbientMenu: $showsAmbientMenu,
                        isAuraFullscreen: $isAuraFullscreen
                    )
                    .environmentObject(runtime)
                    .transition(.opacity)
                }
            }
            .animation(.spring(response: 0.55, dampingFraction: 0.86), value: isAuraFullscreen)
            .animation(.spring(response: 0.45, dampingFraction: 0.88), value: isLandscape)
        }
        .preferredColorScheme(.dark)
    }
}

private struct AuraOperationalEnvironment: View {
    @EnvironmentObject private var runtime: AuraRuntime
    var isLandscape: Bool
    var safeInsets: EdgeInsets
    @Binding var showsAmbientMenu: Bool
    @Binding var isAuraFullscreen: Bool

    var body: some View {
        ZStack(alignment: .top) {
            if isLandscape {
                HStack(spacing: 0) {
                    AuraPresenceArea(isCompact: false, isLandscape: true)
                        .frame(width: presenceWidth)
                        .padding(.leading, max(22, safeInsets.leading + 14))
                        .padding(.vertical, 28)

                    OperationalFeedArea()
                        .padding(.leading, 18)
                        .padding(.trailing, max(30, safeInsets.trailing + 20))
                        .padding(.vertical, 28)
                }
            } else {
                VStack(spacing: 0) {
                    AuraPresenceArea(isCompact: true, isLandscape: false)
                        .padding(.top, max(18, safeInsets.top + 8))
                        .padding(.horizontal, 24)

                    OperationalFeedArea()
                        .padding(.horizontal, 24)
                        .padding(.top, 18)
                        .padding(.bottom, max(20, safeInsets.bottom + 12))
                }
            }

            topControls
                .padding(.top, max(14, safeInsets.top + 6))
                .padding(.horizontal, isLandscape ? 28 : 22)
        }
    }

    private var presenceWidth: CGFloat { 294 }

    private var topControls: some View {
        HStack {
            Button {
                showsAmbientMenu.toggle()
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 38, height: 38)
            }
            .buttonStyle(AuraIconButtonStyle())
            .popover(isPresented: $showsAmbientMenu) {
                AmbientMenuPopover()
                    .environmentObject(runtime)
                    .presentationCompactAdaptation(.popover)
            }

            Spacer()

            Button {
                isAuraFullscreen = true
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 38, height: 38)
            }
            .buttonStyle(AuraIconButtonStyle())
        }
    }
}

private struct AuraPresenceArea: View {
    @EnvironmentObject private var runtime: AuraRuntime
    var isCompact: Bool
    var isLandscape: Bool

    var body: some View {
        VStack(spacing: isCompact ? 12 : 20) {
            AuraPresenceCore(
                mode: runtime.mode,
                attention: runtime.attention,
                audioLevel: runtime.audioLevel
            )
            .scaleEffect(isCompact ? 0.48 : 0.74)
            .frame(height: isCompact ? 154 : 308)
            .frame(maxWidth: .infinity)

            VStack(spacing: 7) {
                Text(runtime.interactionState.displayName)
                    .font(.system(size: isCompact ? 15 : 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)

                Text(presenceLine)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
                    .multilineTextAlignment(.center)
                    .lineLimit(isCompact ? 1 : 3)
            }

            AudioField(level: runtime.audioLevel, isActive: runtime.interactionState == .listening)
                .frame(height: isCompact ? 24 : 34)
                .padding(.horizontal, isCompact ? 32 : 18)

            if !isCompact {
                Spacer(minLength: 0)
                PresenceReadout()
            }
        }
        .padding(isCompact ? 16 : 20)
        .frame(maxWidth: .infinity)
        .background {
            MirrorGlassShape(cornerRadius: 28)
        }
    }

    private var presenceLine: String {
        switch runtime.interactionState {
        case .passive:
            "escuta passiva"
        case .validatingPresence:
            "checagem rapida de presenca"
        case .sessionLocked, .listening:
            "sessao bloqueada por voz"
        case .processing:
            "busca e sintese em andamento"
        case .responding:
            "resposta por voz"
        case .completed:
            "fluxo concluido"
        }
    }
}

private struct OperationalFeedArea: View {
    @EnvironmentObject private var runtime: AuraRuntime

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { reader in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        feedHeader
                        liveTranscription
                        currentResponse
                        searchFlow
                        recentActivity
                    }
                    .padding(.horizontal, 26)
                    .padding(.vertical, 28)
                    .id("feed-bottom")
                }
                .onChange(of: runtime.transcript) { _, _ in
                    withAnimation(.easeOut(duration: 0.35)) {
                        reader.scrollTo("feed-bottom", anchor: .bottom)
                    }
                }
                .onChange(of: runtime.response) { _, _ in
                    withAnimation(.easeOut(duration: 0.35)) {
                        reader.scrollTo("feed-bottom", anchor: .bottom)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            MirrorGlassShape(cornerRadius: 34)
        }
    }

    private var feedHeader: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("ambiente operacional")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .tracking(1.8)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.40))

            Text(headline)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.94))
                .lineLimit(2)
                .minimumScaleFactor(0.76)
        }
    }

    private var liveTranscription: some View {
        FeedBlock(label: "transcricao ao vivo") {
            Text(runtime.transcript.isEmpty ? "Diga Aura e faca uma solicitacao." : runtime.transcript)
                .font(.system(size: 21, weight: .regular, design: .rounded))
                .foregroundStyle(runtime.transcript.isEmpty ? .white.opacity(0.34) : .white.opacity(0.88))
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var currentResponse: some View {
        if let errorMessage = runtime.errorMessage {
            FeedBlock(label: "atencao") {
                Text(errorMessage)
                    .font(.system(size: 18, weight: .regular, design: .rounded))
                    .foregroundStyle(.white.opacity(0.82))
            }
        } else if let response = runtime.response {
            FeedBlock(label: response.category.title.lowercased()) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(response.visibleText)
                        .font(.system(size: 22, weight: .regular, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineSpacing(5)

                    if let source = response.sourceURL?.host() {
                        Text(source)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(Color(red: 0.70, green: 0.80, blue: 1.0).opacity(0.78))
                    }
                }
            }
            .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }

    private var searchFlow: some View {
        FeedBlock(label: "fluxo atual") {
            VStack(spacing: 10) {
                FlowLine(title: "Chamada", value: runtime.interactionState == .passive ? "aguardando" : "Aura detectada", isActive: runtime.interactionState != .passive)
                FlowLine(title: "Presenca", value: presenceValue, isActive: runtime.attention.faceDetected)
                FlowLine(title: "Sessao", value: runtime.interactionState.displayName, isActive: runtime.interactionState.isSessionActive)
                FlowLine(title: "Resposta", value: runtime.response == nil ? "pendente" : "disponivel", isActive: runtime.response != nil)
            }
        }
    }

    @ViewBuilder
    private var recentActivity: some View {
        if !runtime.conversationHistory.isEmpty {
            FeedBlock(label: "continuidade recente") {
                VStack(spacing: 12) {
                    ForEach(runtime.conversationHistory.prefix(4)) { turn in
                        CompactTurnRow(turn: turn)
                    }
                }
            }
        }
    }

    private var headline: String {
        switch runtime.interactionState {
        case .passive:
            "Escutando o ambiente, sem tomar controle."
        case .validatingPresence:
            "Validando presenca antes de abrir a sessao."
        case .sessionLocked, .listening:
            "Sessao de voz ativa. Fale naturalmente."
        case .processing:
            "Interpretando, buscando e condensando."
        case .responding:
            "Aura esta respondendo."
        case .completed:
            "Resposta concluida."
        }
    }

    private var presenceValue: String {
        runtime.attention.faceDetected ? "\(Int(runtime.attention.confidence * 100))%" : "sem leitura recente"
    }
}

private struct AuraFullscreenEnvironment: View {
    @EnvironmentObject private var runtime: AuraRuntime
    @Binding var isPresented: Bool
    var size: CGSize

    var body: some View {
        ZStack(alignment: .topTrailing) {
            AuraBackdrop()

            VStack(spacing: 28) {
                Spacer(minLength: 18)

                AuraPresenceCore(
                    mode: runtime.mode,
                    attention: runtime.attention,
                    audioLevel: runtime.audioLevel
                )
                .scaleEffect(size.width > size.height ? 1.10 : 0.86)
                .frame(height: size.width > size.height ? 430 : 360)

                VStack(spacing: 12) {
                    Text(runtime.interactionState.displayName)
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.94))

                    Text(runtime.response?.visibleText ?? runtime.transcript.ifEmpty("Diga Aura e fale comigo."))
                        .font(.system(size: 19, weight: .regular, design: .rounded))
                        .foregroundStyle(.white.opacity(0.58))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .frame(maxWidth: 720)
                        .lineLimit(4)
                }

                AudioField(level: runtime.audioLevel, isActive: runtime.interactionState == .listening)
                    .frame(width: min(420, size.width * 0.56), height: 38)

                Spacer(minLength: 28)
            }
            .padding(42)

            Button {
                isPresented = false
            } label: {
                Image(systemName: "arrow.down.right.and.arrow.up.left")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(AuraIconButtonStyle())
            .padding(.top, 22)
            .padding(.trailing, 24)
        }
    }
}

private struct FeedBlock<Content: View>: View {
    var label: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .tracking(1.5)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.34))

            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.white.opacity(0.038))
                .overlay(alignment: .top) {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(.white.opacity(0.065), lineWidth: 1)
                }
        }
    }
}

private struct FlowLine: View {
    var title: String
    var value: String
    var isActive: Bool

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(isActive ? Color(red: 0.65, green: 0.78, blue: 1.0) : .white.opacity(0.18))
                .frame(width: 7, height: 7)

            Text(title)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.66))

            Spacer()

            Text(value)
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.42))
                .lineLimit(1)
        }
        .frame(height: 26)
    }
}

private struct CompactTurnRow: View {
    var turn: ConversationTurn

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(turn.query)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.78))
                .lineLimit(1)

            Text(turn.response.visibleText)
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.45))
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PresenceReadout: View {
    @EnvironmentObject private var runtime: AuraRuntime

    var body: some View {
        VStack(spacing: 9) {
            HStack {
                Text("face")
                Spacer()
                Text(runtime.attention.faceDetected ? "presente" : "ambiente")
            }

            HStack {
                Text("confianca")
                Spacer()
                Text("\(Int(runtime.attention.confidence * 100))%")
            }
        }
        .font(.system(size: 12, weight: .regular, design: .rounded))
        .foregroundStyle(.white.opacity(0.42))
        .padding(.horizontal, 4)
    }
}

private struct AmbientMenuPopover: View {
    @EnvironmentObject private var runtime: AuraRuntime

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Aura")
                .font(.system(size: 18, weight: .semibold, design: .rounded))

            Divider().opacity(0.2)

            Label(runtime.interactionState.displayName, systemImage: "waveform")
            Label("\(runtime.activities.count) atividades", systemImage: "clock")
            Label(runtime.preferredModelName, systemImage: "cpu")
        }
        .font(.system(size: 14, weight: .regular, design: .rounded))
        .foregroundStyle(.primary)
        .padding(18)
        .frame(width: 260, alignment: .leading)
    }
}

private struct AudioField: View {
    var level: Double
    var isActive: Bool

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<22) { index in
                Capsule()
                    .fill(Color.white.opacity(isActive ? 0.46 : 0.16))
                    .frame(width: 3, height: height(for: index))
                    .animation(.easeOut(duration: 0.16), value: level)
            }
        }
        .frame(maxWidth: .infinity)
        .opacity(isActive || level > 0.04 ? 1 : 0.55)
    }

    private func height(for index: Int) -> CGFloat {
        let center = 10.5
        let phase = abs(Double(index) - center) / center
        let base = 5 + (1 - phase) * 9
        return base + level * 24 * (0.38 + (1 - phase) * 0.62)
    }
}

private struct MirrorGlassShape: View {
    var cornerRadius: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.ultraThinMaterial.opacity(0.74))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.10),
                                Color.white.opacity(0.025),
                                Color(red: 0.48, green: 0.58, blue: 1.0).opacity(0.035)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(.white.opacity(0.105), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.20), radius: 26, x: 0, y: 16)
    }
}

private struct AuraIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white.opacity(configuration.isPressed ? 0.62 : 0.86))
            .background {
                Circle()
                    .fill(.ultraThinMaterial.opacity(0.75))
                    .overlay {
                        Circle()
                            .stroke(.white.opacity(0.12), lineWidth: 1)
                    }
            }
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        isEmpty ? fallback : self
    }
}
