import SwiftUI

struct AuraResultPanel: View {
    var title: String
    var bodyText: String
    var source: URL?
    var category: SearchCategory?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                    .textCase(.uppercase)
                    .tracking(1.4)

                Spacer()

                if let source {
                    Text(source.host() ?? "source")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(accent.opacity(0.82))
                        .lineLimit(1)
                }
            }

            Text(bodyText)
                .font(.system(size: 18, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))
                .lineSpacing(4)
                .lineLimit(5)
                .minimumScaleFactor(0.84)
        }
        .padding(20)
        .frame(maxWidth: 680, alignment: .leading)
        .background(.white.opacity(0.052), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.075), lineWidth: 1)
        }
    }

    private var accent: Color {
        switch category {
        case .artigos:
            Color(red: 0.94, green: 0.76, blue: 0.36)
        case .tecnologia:
            Color(red: 0.3, green: 0.9, blue: 0.82)
        case .estudos:
            Color(red: 0.72, green: 0.63, blue: 1.0)
        case .geral, nil:
            Color.white.opacity(0.72)
        }
    }
}
