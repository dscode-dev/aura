import Foundation

protocol SearchService {
    func search(_ intent: SearchIntent) async throws -> SearchResult
}

struct DuckDuckGoInstantAnswerService: SearchService {
    func search(_ intent: SearchIntent) async throws -> SearchResult {
        guard intent.isSearchable else {
            return SearchResult(
                title: "Preciso de um pouco mais de contexto",
                summary: "Diga Aura e complete com o que voce quer pesquisar.",
                sourceURL: nil,
                category: intent.category
            )
        }

        var components = URLComponents(string: "https://api.duckduckgo.com/")!
        let categoryQuery = [intent.query, intent.category.queryHint]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        components.queryItems = [
            URLQueryItem(name: "q", value: categoryQuery),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "kl", value: "br-pt"),
            URLQueryItem(name: "no_redirect", value: "1"),
            URLQueryItem(name: "skip_disambig", value: "1")
        ]

        guard let url = components.url else {
            throw AuraRuntimeError.unavailable("Nao consegui montar a busca.")
        }

        let (data, _) = try await URLSession.shared.data(from: url)
        let response = try JSONDecoder().decode(DuckDuckGoResponse.self, from: data)

        let title = response.heading.nonEmpty ?? "Resultado encontrado"
        let summary = response.abstractText.nonEmpty
            ?? response.answer.nonEmpty
            ?? response.relatedTopics.first?.text?.nonEmpty
            ?? "Encontrei referencias sobre o tema, mas nao havia uma resposta compacta disponivel nessa fonte."

        return SearchResult(
            title: title,
            summary: summary.compactSearchSummary(),
            sourceURL: response.abstractURL.flatMap(URL.init(string:)),
            category: intent.category
        )
    }
}

private struct DuckDuckGoResponse: Decodable {
    var heading: String
    var abstractText: String
    var abstractURL: String?
    var answer: String
    var relatedTopics: [RelatedTopic]

    enum CodingKeys: String, CodingKey {
        case heading = "Heading"
        case abstractText = "AbstractText"
        case abstractURL = "AbstractURL"
        case answer = "Answer"
        case relatedTopics = "RelatedTopics"
    }
}

private struct RelatedTopic: Decodable {
    var text: String?

    enum CodingKeys: String, CodingKey {
        case text = "Text"
    }
}

private extension String {
    var nonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func compactSearchSummary(maxCharacters: Int = 360) -> String {
        let cleaned = replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count > maxCharacters else { return cleaned }

        let index = cleaned.index(cleaned.startIndex, offsetBy: maxCharacters)
        let prefix = cleaned[..<index]
        if let sentenceEnd = prefix.lastIndex(where: { ".!?".contains($0) }) {
            return String(prefix[...sentenceEnd])
        }
        return String(prefix) + "..."
    }
}
