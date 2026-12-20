import Foundation
import SwiftUI

@MainActor
final class PaperLibrary: ObservableObject {
    @Published private(set) var papers: [Paper] = []
    @Published var query = ""
    @Published var filter: LibraryFilter = .all
    @Published var language: ReadingLanguage = .zh
    @Published var fontSize: Double = 18
    @Published private(set) var saved: Set<String> = []
    @Published private(set) var later: Set<String> = []
    @Published private(set) var read: Set<String> = []
    @Published private(set) var notes: [String: String] = [:]
    @Published private(set) var pins: [String: Set<String>] = [:]
    @Published var lastOpenedID: String?

    private let defaults = UserDefaults.standard
    private let storeKey = "paper-reader.ios.v1"

    var latestDay: String { papers.first?.day ?? "" }

    var todayPapers: [Paper] {
        papers.filter { $0.day == latestDay && matches($0) }
    }

    var libraryPapers: [Paper] {
        papers.filter(matches)
    }

    var savedPapers: [Paper] {
        papers.filter { paper in
            (saved.contains(paper.id) || later.contains(paper.id) || !(notes[paper.id] ?? "").isEmpty) && matches(paper)
        }
    }

    var lastOpened: Paper? {
        guard let lastOpenedID else { return nil }
        return papers.first { $0.id == lastOpenedID }
    }

    init() {
        loadCatalog()
        loadState()
    }

    func paper(id: String) -> Paper? {
        papers.first { $0.id == id }
    }

    func matches(_ paper: Paper) -> Bool {
        if !query.isEmpty {
            return paper.searchableText.contains(query.lowercased())
        }
        switch filter {
        case .all:
            return true
        case .loop:
            return paper.mentionsLoop
        default:
            return paper.topic == filter.rawValue
        }
    }

    func markRead(_ paper: Paper) {
        read.insert(paper.id)
        lastOpenedID = paper.id
        persist()
    }

    func toggleSaved(_ id: String) {
        if saved.contains(id) { saved.remove(id) } else { saved.insert(id) }
        persist()
    }

    func toggleLater(_ id: String) {
        if later.contains(id) { later.remove(id) } else { later.insert(id) }
        persist()
    }

    func setNote(_ id: String, _ text: String) {
        notes[id] = text
        persist()
    }

    func togglePin(paperID: String, key: String) {
        var set = pins[paperID] ?? []
        if set.contains(key) { set.remove(key) } else { set.insert(key) }
        pins[paperID] = set
        persist()
    }

    func related(to paper: Paper) -> [Paper] {
        let tokens = paper.displayTitle
            .lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
            .filter { $0.count >= 4 }
        return papers
            .filter { $0.id != paper.id }
            .map { other -> (Paper, Int) in
                let hay = other.displayTitle.lowercased()
                let score = tokens.reduce(0) { $0 + (hay.contains($1) ? 1 : 0) }
                return (other, score)
            }
            .filter { $0.1 >= 1 }
            .sorted { $0.1 > $1.1 }
            .prefix(4)
            .map(\.0)
    }

    func sentences(for paper: Paper, language: ReadingLanguage) -> [String] {
        if language == .en {
            let text = paper.summary.isEmpty ? paper.summaryZh : paper.summary
            return Self.splitSentences(text, english: true)
        }
        let text = paper.summaryZh.isEmpty ? paper.summary : paper.summaryZh
        return Self.splitSentences(text, english: false)
    }

    static func splitSentences(_ text: String, english: Bool) -> [String] {
        let chars = Array(text)
        var parts: [String] = []
        var current = ""
        for (index, character) in chars.enumerated() {
            current.append(character)
            let endsSentence: Bool
            if english {
                if character == "!" || character == "?" {
                    endsSentence = true
                } else if character == "." {
                    let previous = index > 0 ? chars[index - 1] : nil
                    let next = index + 1 < chars.count ? chars[index + 1] : nil
                    let decimal = previous?.isNumber == true && next?.isNumber == true
                    let boundary = next == nil || next?.isWhitespace == true
                    endsSentence = !decimal && boundary
                } else {
                    endsSentence = false
                }
            } else {
                endsSentence = character == "。" || character == "！" || character == "？"
            }
            if endsSentence {
                let piece = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !piece.isEmpty { parts.append(piece) }
                current = ""
            }
        }
        let tail = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !tail.isEmpty { parts.append(tail) }
        return parts.isEmpty ? [text] : parts
    }

    private func loadCatalog() {
        guard let url = Bundle.main.url(forResource: "papers", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(PaperCatalog.self, from: data) else {
            papers = []
            return
        }
        papers = catalog.papers
    }

    private func loadState() {
        guard let data = defaults.data(forKey: storeKey),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else { return }
        language = ReadingLanguage(rawValue: state.language) ?? .zh
        fontSize = state.fontSize
        saved = Set(state.saved)
        later = Set(state.later)
        read = Set(state.read)
        notes = state.notes
        pins = state.pins.mapValues { Set($0) }
        lastOpenedID = state.lastOpenedID
    }

    private func persist() {
        let state = PersistedState(
            language: language.rawValue,
            fontSize: fontSize,
            saved: Array(saved),
            later: Array(later),
            read: Array(read),
            notes: notes,
            pins: pins.mapValues { Array($0) },
            lastOpenedID: lastOpenedID
        )
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: storeKey)
        }
    }

    func persistPreferences() {
        persist()
    }
}

private struct PersistedState: Codable {
    var language: String
    var fontSize: Double
    var saved: [String]
    var later: [String]
    var read: [String]
    var notes: [String: String]
    var pins: [String: [String]]
    var lastOpenedID: String?
}
