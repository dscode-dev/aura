import SwiftUI

struct AuraBackdrop: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.03, green: 0.032, blue: 0.036),
                Color(red: 0.08, green: 0.076, blue: 0.07),
                Color(red: 0.025, green: 0.038, blue: 0.036)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.10),
                            Color(red: 0.1, green: 0.84, blue: 0.76).opacity(0.10),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 320)
        }
        .ignoresSafeArea()
    }
}
