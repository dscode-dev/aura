import SwiftUI

struct AuraPresenceCore: View {
    var mode: AuraMode
    var attention: AttentionSnapshot
    var audioLevel: Double
    @State private var breathing = false

    var body: some View {
        ZStack {
            ForEach(0..<3) { index in
                Circle()
                    .stroke(ringGradient.opacity(0.23 - Double(index) * 0.045), lineWidth: 1)
                    .frame(width: 236 + CGFloat(index * 72), height: 236 + CGFloat(index * 72))
                    .scaleEffect((breathing ? 1.014 : 0.994) + CGFloat(audioLevel) * CGFloat(index + 1) * 0.03)
                    .animation(.easeOut(duration: 0.18), value: audioLevel)
                    .animation(.easeInOut(duration: 3.2 + Double(index) * 0.55).repeatForever(autoreverses: true), value: breathing)
            }

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.13),
                            Color(red: 0.30, green: 0.40, blue: 0.75).opacity(0.10),
                            Color.white.opacity(0.035)
                        ],
                        center: .topLeading,
                        startRadius: 12,
                        endRadius: 116
                    )
                )
                .overlay {
                    Circle()
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                }
                .frame(width: 204, height: 204)
                .shadow(color: activeColor.opacity(mode == .dormant ? 0.10 : 0.26), radius: 48)

            VStack(spacing: 12) {
                Text("A")
                    .font(.system(size: 74, weight: .ultraLight, design: .rounded))
                    .foregroundStyle(.white.opacity(0.94))
                    .scaleEffect(mode == .listening ? 1 + audioLevel * 0.035 : 1)
                    .animation(.easeOut(duration: 0.16), value: audioLevel)

                Text(mode.displayName.uppercased())
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .tracking(2)
                    .foregroundStyle(activeColor.opacity(0.92))
            }

            Circle()
                .trim(from: 0, to: max(0.08, attention.confidence))
                .stroke(activeColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 224, height: 224)
                .animation(.spring(response: 0.45, dampingFraction: 0.82), value: attention.confidence)
        }
        .frame(height: 360)
        .onAppear {
            breathing = true
        }
    }

    private var activeColor: Color {
        switch mode {
        case .dormant:
            Color.white.opacity(0.42)
        case .perceiving:
            Color(red: 0.62, green: 0.78, blue: 1.0)
        case .listening:
            Color(red: 0.50, green: 0.86, blue: 1.0)
        case .thinking:
            Color(red: 0.76, green: 0.67, blue: 1.0)
        case .responding:
            Color(red: 0.70, green: 0.90, blue: 0.96)
        }
    }

    private var ringGradient: AngularGradient {
        AngularGradient(
            colors: [
                Color.white.opacity(0.2),
                Color(red: 0.50, green: 0.72, blue: 1.0),
                Color(red: 0.68, green: 0.86, blue: 1.0),
                Color(red: 0.76, green: 0.67, blue: 1.0),
                Color.white.opacity(0.2)
            ],
            center: .center
        )
    }
}
