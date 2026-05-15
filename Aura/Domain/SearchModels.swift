import Foundation

enum SearchCategory: String, CaseIterable, Identifiable {
    case artigos
    case tecnologia
    case estudos
    case geral

    var id: String { rawValue }

    var title: String {
        switch self {
        case .artigos: "Artigos"
        case .tecnologia: "Tecnologia"
        case .estudos: "Estudos"
        case .geral: "Geral"
        }
    }

    var queryHint: String {
        switch self {
        case .artigos:
            "artigo"
        case .tecnologia:
            "tecnologia"
        case .estudos:
            "estudo pesquisa"
        case .geral:
            ""
        }
    }
}

struct SearchIntent: Equatable {
    var rawTranscript: String
    var query: String
    var category: SearchCategory

    var isSearchable: Bool {
        query.trimmingCharacters(in: .whitespacesAndNewlines).count > 2
    }
}

struct SearchResult: Equatable {
    var title: String
    var summary: String
    var sourceURL: URL?
    var category: SearchCategory
}

struct AuraResponse: Equatable {
    var spokenText: String
    var visibleText: String
    var sourceURL: URL?
    var query: String
    var category: SearchCategory
}
