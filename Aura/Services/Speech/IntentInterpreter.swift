import Foundation

protocol IntentInterpreting {
    func interpret(transcript: String) -> SearchIntent
}

struct DeterministicIntentInterpreter: IntentInterpreting {
    func interpret(transcript: String) -> SearchIntent {
        var query = transcript
            .replacingOccurrences(of: #"(?i)\baura\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bpesquise por\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bpesquise\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bprocure por\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bprocure\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bbusque por\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bbusque\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bo que e\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bo que eh\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bo que é\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bsearch for\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\blook up\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bfind\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if query.hasSuffix("?") {
            query.removeLast()
        }

        return SearchIntent(rawTranscript: transcript, query: query, category: classify(query: query))
    }

    private func classify(query: String) -> SearchCategory {
        let normalized = query.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))

        if normalized.contains("artigo") || normalized.contains("noticia") || normalized.contains("materia") {
            return .artigos
        }

        if normalized.contains("tecnologia") || normalized.contains("apple") || normalized.contains("ia") || normalized.contains("swift") || normalized.contains("software") || normalized.contains("chip") {
            return .tecnologia
        }

        if normalized.contains("estudo") || normalized.contains("pesquisa") || normalized.contains("paper") || normalized.contains("universidade") || normalized.contains("cientifico") {
            return .estudos
        }

        return .geral
    }
}
