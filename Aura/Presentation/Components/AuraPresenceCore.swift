import SwiftUI

struct AuraPresenceCore: View {
    var mode: AuraMode
    var attention: AttentionSnapshot
    var audioLevel: Double

    var body: some View {
        ZStack {
            ForEach(0..<3) { index in
                Circle()
                    .stroke(ringGradient.opacity(0.34 - Double(index) * 0.07), lineWidth: 1.2)
                    .frame(width: 250 + CGFloat(index * 70), height: 250 + CGFloat(index * 70))
                    .scaleEffect(1 + CGFloat(audioLevel) * CGFloat(index + 1) * 0.025)
                    .animation(.easeOut(duration: 0.18), value: audioLevel)
            }

            Circle()
                .fill(.ultraThinMaterial)
                .overlay {
                    Circle()
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                }
                .frame(width: 210, height: 210)
                .shadow(color: activeColor.opacity(mode == .dormant ? 0.12 : 0.34), radius: 42)

            VStack(spacing: 12) {
                Text("A")
                    .font(.system(size: 76, weight: .thin, design: .rounded))
                    .foregroundStyle(.white.opacity(0.94))

                Text(mode.displayName.uppercased())
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .tracking(2.2)
                    .foregroundStyle(activeColor.opacity(0.92))
            }

            Circle()
                .trim(from: 0, to: max(0.08, attention.confidence))
                .stroke(activeColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 232, height: 232)
                .animation(.spring(response: 0.45, dampingFraction: 0.82), value: attention.confidence)
        }
        .frame(height: 390)
    }

    private var activeColor: Color {
        switch mode {
        case .dormant:
            Color.white.opacity(0.48)
        case .perceiving:
            Color(red: 0.3, green: 0.9, blue: 0.82)
        case .listening:
            Color(red: 0.94, green: 0.76, blue: 0.36)
        case .thinking:
            Color(red: 0.72, green: 0.63, blue: 1.0)
        case .responding:
            Color(red: 0.52, green: 0.86, blue: 0.56)
        }
    }

    private var ringGradient: AngularGradient {
        AngularGradient(
            colors: [
                Color.white.opacity(0.2),
                Color(red: 0.3, green: 0.9, blue: 0.82),
                Color(red: 0.94, green: 0.76, blue: 0.36),
                Color(red: 0.72, green: 0.63, blue: 1.0),
                Color.white.opacity(0.2)
            ],
            center: .center
        )
    }
}
