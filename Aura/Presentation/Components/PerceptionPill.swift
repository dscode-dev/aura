import SwiftUI

struct PerceptionPill: View {
    var label: String
    var isActive: Bool

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(isActive ? Color(red: 0.3, green: 0.9, blue: 0.82) : Color.white.opacity(0.24))
                .frame(width: 7, height: 7)

            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(isActive ? 0.86 : 0.48))
        }
        .padding(.horizontal, 12)
        .frame(height: 32)
        .background(.white.opacity(0.055), in: Capsule())
        .overlay {
            Capsule()
                .stroke(.white.opacity(0.10), lineWidth: 1)
        }
    }
}
