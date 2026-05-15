import SwiftUI

struct AuraBackdrop: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.018, green: 0.021, blue: 0.029),
                Color(red: 0.032, green: 0.038, blue: 0.055),
                Color(red: 0.012, green: 0.015, blue: 0.023)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.07),
                            Color(red: 0.36, green: 0.54, blue: 1.0).opacity(0.10),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 360)
        }
        .ignoresSafeArea()
    }
}
