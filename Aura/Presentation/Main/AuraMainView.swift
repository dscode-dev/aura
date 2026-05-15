import SwiftUI

struct AuraMainView: View {
    @EnvironmentObject private var runtime: AuraRuntime

    var body: some View {
        ZStack {
            AuraBackdrop()

            VStack(spacing: 22) {
                header

                AuraPresenceCore(
                    mode: runtime.mode,
                    attention: runtime.attention,
                    audioLevel: runtime.audioLevel
                )
                .padding(.top, 8)

                VStack(spacing: 10) {
                    Text(runtime.interactionState.displayName)
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))

                    Text(statusDetail)
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundStyle(.white.opacity(0.50))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 560)
                        .lineLimit(2)
                }

                AudioActivityStrip(level: runtime.audioLevel, isActive: runtime.interactionState == .capturingRequest)

                responsePanel

                recentConversation

                Spacer(minLength: 12)
            }
            .padding(.horizontal, 56)
            .padding(.top, 26)
            .padding(.bottom, 16)
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Aura")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)

                Text("presença local, voz e percepção")
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(.white.opacity(0.42))
            }

            Spacer()

            HStack(spacing: 10) {
                PerceptionPill(label: runtime.attention.faceDetected ? "Face" : "Sem face", isActive: runtime.attention.faceDetected)
                PerceptionPill(label: runtime.attention.attentionDirected ? "Atencao" : "Ambiente", isActive: runtime.attention.attentionDirected)
            }
        }
    }

    @ViewBuilder
    private var responsePanel: some View {
        VStack(spacing: 12) {
            if let errorMessage = runtime.errorMessage {
                AuraResultPanel(title: "Permissao necessaria", bodyText: errorMessage, source: nil, category: nil)
            } else if let response = runtime.response {
                AuraResultPanel(title: response.category.title, bodyText: response.visibleText, source: response.sourceURL, category: response.category)
            } else if !runtime.transcript.isEmpty && runtime.interactionState == .capturingRequest {
                AuraResultPanel(title: "Transcricao", bodyText: runtime.transcript, source: nil, category: nil)
            }
        }
        .frame(minHeight: 126)
    }

    @ViewBuilder
    private var recentConversation: some View {
        if !runtime.conversationHistory.isEmpty {
            VStack(spacing: 8) {
                ForEach(runtime.conversationHistory.prefix(2)) { turn in
                    ConversationTurnView(turn: turn)
                }
            }
            .frame(maxWidth: 720)
            .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }

    private var statusDetail: String {
        switch runtime.mode {
        case .dormant:
            "Escuta passiva ativa. Diga Aura para iniciar."
        case .perceiving:
            "Presença recente disponível para validar a próxima chamada."
        case .listening:
            runtime.transcript.isEmpty ? "Sessão bloqueada. Pode falar naturalmente." : runtime.transcript
        case .thinking:
            "Buscando, filtrando e resumindo em portugues."
        case .responding:
            "Respondendo por voz e na interface."
        }
    }
}

private struct AudioActivityStrip: View {
    var level: Double
    var isActive: Bool

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<18) { index in
                Capsule()
                    .fill(Color.white.opacity(isActive ? 0.52 : 0.18))
                    .frame(width: 3, height: height(for: index))
                    .animation(.easeOut(duration: 0.16), value: level)
            }
        }
        .frame(height: 30)
        .opacity(isActive || level > 0.05 ? 1 : 0.55)
    }

    private func height(for index: Int) -> CGFloat {
        let phase = abs(Double(index - 9)) / 9
        let base = 5 + (1 - phase) * 10
        return base + level * 24 * (0.45 + (1 - phase) * 0.55)
    }
}
