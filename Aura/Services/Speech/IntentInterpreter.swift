import Foundation

protocol IntentInterpreting {
    func interpret(transcript: String) -> SearchIntent
}

struct DeterministicIntentInterpreter: IntentInterpreting {
    func interpret(transcript: String) -> SearchIntent {
        var query = transcript
            .replacingOccurrences(of: #"(?i)\baura\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bsearch for\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\blook up\b"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"(?i)\bfind\b"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if query.hasSuffix("?") {
            query.removeLast()
        }

        return SearchIntent(rawTranscript: transcript, query: query)
    }
}
