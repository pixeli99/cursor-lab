import Foundation

struct PaperLink: Codable, Hashable, Identifiable {
    var label: String
    var href: String
    var id: String { href }
}

struct Paper: Codable, Identifiable, Hashable {
    var id: String
    var notionUrl: String
    var title: String
    var titleZh: String
    var summary: String
    var summaryZh: String
    var topic: String
    var runLabel: String
    var runStart: String
    var sourcesText: String
    var links: [PaperLink]
    var arxivId: String?

    var displayTitle: String { titleZh.isEmpty ? title : titleZh }
    var readingTitle: String { Self.shortTitle(displayTitle) }
    var readingTitleEN: String { Self.shortTitle(title) }
    var day: String { String(runLabel.prefix(10)) }

    private static func shortTitle(_ raw: String) -> String {
        let markers = ["（arXiv:", "(arXiv:", " — arXiv:", " - arXiv:"]
        for marker in markers {
            if let range = raw.range(of: marker) {
                return String(raw[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return raw
    }

    var searchableText: String {
        [title, titleZh, summary, summaryZh, topic, arxivId ?? ""].joined(separator: " ").lowercased()
    }

    var mentionsLoop: Bool {
        searchableText.range(of: "loop|循环|recurr", options: .regularExpression) != nil
    }
}

struct PaperCatalog: Codable {
    var source: String
    var exportedAt: String
    var count: Int
    var papers: [Paper]
}

enum ReadingLanguage: String, CaseIterable, Identifiable {
    case zh
    case en
    case both

    var id: String { rawValue }

    var title: String {
        switch self {
        case .zh: return "中"
        case .en: return "EN"
        case .both: return "对照"
        }
    }

    var menuTitle: String {
        switch self {
        case .zh: return "中文"
        case .en: return "EN"
        case .both: return "对照"
        }
    }
}

enum LibraryFilter: String, CaseIterable, Identifiable {
    case all = "全部"
    case loop = "循环"
    case models = "大模型与推理"
    case vision = "视觉与生成"
    case training = "训练与优化"
    case tools = "开源与工具"
    case discussion = "讨论与观点"

    var id: String { rawValue }
}
