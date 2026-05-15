import SwiftUI

struct AuraMainView: View {
    @EnvironmentObject private var runtime: AuraRuntime

    var body: some View {
        ZStack {
            AuraBackdrop()

            VStack(spacing: 34) {
                topBar

                Spacer(minLength: 16)

                AuraPresenceCore(
                    mode: runtime.mode,
                    attention: runtime.attention,
                    audioLevel: runtime.audioLevel
                )

                VStack(spacing: 14) {
                    Text(runtime.mode.systemLine)
                        .font(.system(size: 18, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))

                    Text(statusDetail)
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundStyle(.white.opacity(0.54))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 520)
                        .lineLimit(3)
                }

                responsePanel

                Spacer(minLength: 24)
            }
            .padding(.horizontal, 48)
            .padding(.vertical, 34)
        }
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Aura")
                    .font(.system(size: 25, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)

                Text("local perceptual runtime")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.48))
            }

            Spacer()

            HStack(spacing: 10) {
                PerceptionPill(label: runtime.attention.faceDetected ? "Face" : "No face", isActive: runtime.attention.faceDetected)
                PerceptionPill(label: runtime.attention.attentionDirected ? "Attention" : "Ambient", isActive: runtime.attention.attentionDirected)
            }
        }
    }

    @ViewBuilder
    private var responsePanel: some View {
        VStack(spacing: 12) {
            if let errorMessage = runtime.errorMessage {
                AuraResultPanel(title: "Permission needed", bodyText: errorMessage, source: nil)
            } else if let response = runtime.response {
                AuraResultPanel(title: "Result", bodyText: response.visibleText, source: response.sourceURL)
            } else if !runtime.transcript.isEmpty && runtime.mode == .listening {
                AuraResultPanel(title: "Heard", bodyText: runtime.transcript, source: nil)
            }
        }
        .frame(minHeight: 144)
    }

    private var statusDetail: String {
        switch runtime.mode {
        case .dormant:
            "Camera perception and passive audio are active. Commands stay inactive until attention and the wake phrase align."
        case .perceiving:
            "Say Aura with a search request."
        case .listening:
            runtime.transcript.isEmpty ? "Listening for the full request." : runtime.transcript
        case .thinking:
            "Searching and compressing the result."
        case .responding:
            "Speaking the answer."
        }
    }
}
