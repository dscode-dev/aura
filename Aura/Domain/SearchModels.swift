import Foundation

struct SearchIntent: Equatable {
    var rawTranscript: String
    var query: String

    var isSearchable: Bool {
        query.trimmingCharacters(in: .whitespacesAndNewlines).count > 2
    }
}

struct SearchResult: Equatable {
    var title: String
    var summary: String
    var sourceURL: URL?
}

struct AuraResponse: Equatable {
    var spokenText: String
    var visibleText: String
    var sourceURL: URL?
}
