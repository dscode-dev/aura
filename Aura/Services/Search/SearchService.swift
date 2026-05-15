import Foundation

protocol SearchService {
    func search(_ intent: SearchIntent) async throws -> SearchResult
}

struct DuckDuckGoInstantAnswerService: SearchService {
    func search(_ intent: SearchIntent) async throws -> SearchResult {
        guard intent.isSearchable else {
            return SearchResult(
                title: "I need a little more to search",
                summary: "Say Aura followed by what you want me to look up.",
                sourceURL: nil
            )
        }

        var components = URLComponents(string: "https://api.duckduckgo.com/")!
        components.queryItems = [
            URLQueryItem(name: "q", value: intent.query),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "no_redirect", value: "1"),
            URLQueryItem(name: "skip_disambig", value: "1")
        ]

        guard let url = components.url else {
            throw AuraRuntimeError.unavailable("Unable to build search URL.")
        }

        let (data, _) = try await URLSession.shared.data(from: url)
        let response = try JSONDecoder().decode(DuckDuckGoResponse.self, from: data)

        let title = response.heading.nonEmpty ?? "Search result"
        let summary = response.abstractText.nonEmpty
            ?? response.answer.nonEmpty
            ?? response.relatedTopics.first?.text?.nonEmpty
            ?? "I found the topic, but there was not a compact instant answer available."

        return SearchResult(
            title: title,
            summary: summary,
            sourceURL: response.abstractURL.flatMap(URL.init(string:))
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
}
