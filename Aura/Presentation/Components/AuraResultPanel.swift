import SwiftUI

struct AuraResultPanel: View {
    var title: String
    var bodyText: String
    var source: URL?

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
                        .foregroundStyle(Color(red: 0.3, green: 0.9, blue: 0.82).opacity(0.82))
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
        .padding(22)
        .frame(maxWidth: 680, alignment: .leading)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        }
    }
}
