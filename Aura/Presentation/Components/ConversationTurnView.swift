import SwiftUI

struct ConversationTurnView: View {
    var turn: ConversationTurn

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "waveform")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 30, height: 30)
                .background(.white.opacity(0.07), in: Circle())

            VStack(alignment: .leading, spacing: 5) {
                Text(turn.query)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.82))
                    .lineLimit(1)

                Text(turn.response.visibleText)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(.white.opacity(0.52))
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(12)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
    }

    private var accent: Color {
        switch turn.response.category {
        case .artigos:
            Color(red: 0.94, green: 0.76, blue: 0.36)
        case .tecnologia:
            Color(red: 0.3, green: 0.9, blue: 0.82)
        case .estudos:
            Color(red: 0.72, green: 0.63, blue: 1.0)
        case .geral:
            Color.white.opacity(0.72)
        }
    }
}
