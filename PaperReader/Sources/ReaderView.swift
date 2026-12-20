import SwiftUI

struct ReaderView: View {
    @EnvironmentObject private var library: PaperLibrary
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dismiss) private var dismiss
    let paper: Paper
    @State private var note = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                languageBody
                links
                actions
                noteEditor
                related
            }
            .padding(20)
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity)
            .safeAreaPadding(.trailing, 8)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(paper.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if horizontalSizeClass != .regular {
                ToolbarItem(placement: .topBarLeading) {
                    Button("返回") { dismiss() }
                        .accessibilityLabel("返回目录")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(ReadingLanguage.allCases) { language in
                        Button(language.title) {
                            library.language = language
                            library.persistPreferences()
                        }
                    }
                    Button("缩小字号") {
                        library.fontSize = max(15, library.fontSize - 1)
                        library.persistPreferences()
                    }
                    Button("放大字号") {
                        library.fontSize = min(24, library.fontSize + 1)
                        library.persistPreferences()
                    }
                } label: {
                    Text(library.language.title)
                }
                .accessibilityLabel("阅读设置")
            }
        }
        .onAppear {
            library.markRead(paper)
            note = library.notes[paper.id] ?? ""
        }
        .onChange(of: paper.id) { _, _ in
            library.markRead(paper)
            note = library.notes[paper.id] ?? ""
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(paper.topic).foregroundStyle(.tint)
                Spacer()
                Text(paper.runLabel).foregroundStyle(.secondary)
            }
            .font(.caption)
            Text(library.language == .en ? paper.title : paper.displayTitle)
                .font(.title2.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if library.language != .en {
                Text(paper.title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("点一句就能标出来，方便回头看。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var languageBody: some View {
        if library.language == .both {
            let layout = horizontalSizeClass == .regular
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
                : AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            layout {
                languageCard(title: "中文", language: .zh)
                languageCard(title: "English", language: .en)
            }
        } else {
            sentenceBlock(language: library.language)
        }
    }

    private func languageCard(title: String, language: ReadingLanguage) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tint)
            sentenceBlock(language: language)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func sentenceBlock(language: ReadingLanguage) -> some View {
        let sentences = library.sentences(for: paper, language: language)
        let pinned = library.pins[paper.id] ?? []
        return VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(sentences.enumerated()), id: \.offset) { index, sentence in
                let key = "\(language.rawValue):\(index)"
                Text(sentence)
                    .font(.system(size: library.fontSize))
                    .lineSpacing(6)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 2)
                    .padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(pinned.contains(key) ? Color.yellow.opacity(0.45) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                    .onTapGesture {
                        library.togglePin(paperID: paper.id, key: key)
                    }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(sentence)
            }
        }
    }

    private var links: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("原文").font(.headline)
            FlowLinks(links: paper.links)
        }
    }

    private var actions: some View {
        HStack {
            Button(library.saved.contains(paper.id) ? "已收藏" : "收藏") {
                library.toggleSaved(paper.id)
            }
            .buttonStyle(.borderedProminent)
            Button(library.later.contains(paper.id) ? "已标稍后" : "稍后读") {
                library.toggleLater(paper.id)
            }
            .buttonStyle(.bordered)
            if let url = URL(string: paper.notionUrl) {
                Link("Notion 原文", destination: url)
            }
        }
    }

    private var noteEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("笔记").font(.headline)
            TextEditor(text: $note)
                .frame(minHeight: 110)
                .padding(8)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                .onChange(of: note) { _, newValue in
                    library.setNote(paper.id, newValue)
                }
        }
    }

    @ViewBuilder
    private var related: some View {
        let items = library.related(to: paper)
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("相关条目").font(.headline)
                ForEach(items) { item in
                    NavigationLink(value: item.id) {
                        Text(item.displayTitle)
                            .font(.subheadline)
                    }
                }
            }
        }
    }
}

struct FlowLinks: View {
    let links: [PaperLink]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(links.filter { $0.href.hasPrefix("http") }) { link in
                if let url = URL(string: link.href) {
                    Link(link.label, destination: url)
                }
            }
        }
    }
}
