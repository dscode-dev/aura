import SwiftUI

struct ActivitiesView: View {
    @EnvironmentObject private var runtime: AuraRuntime

    var body: some View {
        ZStack {
            AuraBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    if runtime.activities.isEmpty {
                        EmptyStatePanel(
                            title: "Nenhuma atividade ainda",
                            message: "Quando Aura responder uma busca, o historico operacional aparece aqui."
                        )
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(runtime.activities) { activity in
                                ActivityRow(activity: activity)
                            }
                        }
                    }
                }
                .padding(.horizontal, 42)
                .padding(.vertical, 34)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Atividades")
                .font(.system(size: 34, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

            Text("Linha do tempo curta das interacoes recentes.")
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.54))
        }
    }
}

private struct ActivityRow: View {
    var activity: ActivityEvent

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: activity.status == .completed ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(activity.status == .completed ? accent : Color(red: 1.0, green: 0.48, blue: 0.42))
                .frame(width: 34, height: 34)
                .background(.white.opacity(0.06), in: Circle())

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 10) {
                    Text(activity.title)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)

                    Text(activity.category.title)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 8)
                        .frame(height: 23)
                        .background(accent.opacity(0.11), in: Capsule())
                }

                Text(activity.detail)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(3)

                Text(activity.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.36))
            }

            Spacer()
        }
        .padding(16)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.09), lineWidth: 1)
        }
    }

    private var accent: Color {
        switch activity.category {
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

private struct EmptyStatePanel: View {
    var title: String
    var message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))

            Text(message)
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.52))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.09), lineWidth: 1)
        }
    }
}
