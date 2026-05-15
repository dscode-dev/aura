import SwiftUI

struct InsightsView: View {
    @EnvironmentObject private var runtime: AuraRuntime

    var body: some View {
        ZStack {
            AuraBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
                        InsightCard(title: "Interacoes", value: "\(runtime.conversationHistory.count)", subtitle: "na sessao atual", tint: Color(red: 0.3, green: 0.9, blue: 0.82))
                        InsightCard(title: "Buscas", value: "\(runtime.activities.filter { $0.status == .completed }.count)", subtitle: "concluidas", tint: Color(red: 0.94, green: 0.76, blue: 0.36))
                        InsightCard(title: "Categoria ativa", value: topCategory, subtitle: "mais recorrente", tint: Color(red: 0.72, green: 0.63, blue: 1.0))
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Topicos pesquisados")
                            .font(.system(size: 19, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))

                        ForEach(SearchCategory.allCases) { category in
                            CategoryBar(
                                category: category,
                                count: runtime.categoryCounts[category, default: 0],
                                maxCount: maxCategoryCount
                            )
                        }
                    }
                    .padding(22)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(.white.opacity(0.09), lineWidth: 1)
                    }
                }
                .padding(.horizontal, 42)
                .padding(.vertical, 34)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Insights")
                .font(.system(size: 34, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

            Text("Sinais simples da atividade cognitiva local.")
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.54))
        }
    }

    private var topCategory: String {
        runtime.categoryCounts.max(by: { $0.value < $1.value })?.key.title ?? "Geral"
    }

    private var maxCategoryCount: Int {
        max(1, runtime.categoryCounts.values.max() ?? 1)
    }
}

private struct InsightCard: View {
    var title: String
    var value: String
    var subtitle: String
    var tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.54))

            Text(value)
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(subtitle)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(tint.opacity(0.82))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.18), lineWidth: 1)
        }
    }
}

private struct CategoryBar: View {
    var category: SearchCategory
    var count: Int
    var maxCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(category.title)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.72))

                Spacer()

                Text("\(count)")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.52))
            }

            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(.white.opacity(0.08))
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(tint)
                            .frame(width: proxy.size.width * CGFloat(count) / CGFloat(maxCount))
                    }
            }
            .frame(height: 8)
        }
    }

    private var tint: Color {
        switch category {
        case .artigos:
            Color(red: 0.94, green: 0.76, blue: 0.36)
        case .tecnologia:
            Color(red: 0.3, green: 0.9, blue: 0.82)
        case .estudos:
            Color(red: 0.72, green: 0.63, blue: 1.0)
        case .geral:
            Color.white.opacity(0.58)
        }
    }
}
