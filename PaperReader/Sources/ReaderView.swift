import SwiftUI

struct ReaderView: View {
    @EnvironmentObject private var library: PaperLibrary
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dismiss) private var dismiss
    let paper: Paper
    @State private var note = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                languageSwitch
                languageBody
                links
                actions
                noteEditor
                related
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.trailing, horizontalSizeClass == .regular ? 36 : 64)
        }
        .background(Palette.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(horizontalSizeClass != .regular)
        .toolbar {
            if horizontalSizeClass != .regular {
                ToolbarItem(placement: .topBarLeading) {
                    Button("返回") { dismiss() }
                        .accessibilityLabel("返回目录")
                }
            }
        }
        .toolbarBackground(Palette.paper, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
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
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(paper.topic)
                    .foregroundStyle(Palette.accent)
                Text(paper.day)
                    .foregroundStyle(Palette.muted)
                Spacer()
            }
            .font(.caption.weight(.medium))

            Text(library.language == .en ? paper.readingTitleEN : paper.readingTitle)
                .font(ReadingFont.title(26))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)

            if library.language != .en {
                Text(paper.readingTitleEN)
                    .font(.subheadline)
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var languageSwitch: some View {
        HStack(spacing: 6) {
            ForEach(ReadingLanguage.allCases) { language in
                let selected = library.language == language
                Button(language.menuTitle) {
                    library.language = language
                    library.persistPreferences()
                }
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .foregroundStyle(selected ? Palette.paper : Palette.ink)
                .background(selected ? Palette.ink : Palette.card, in: Capsule())
                .overlay(Capsule().stroke(selected ? Palette.ink : Palette.line, lineWidth: 1))
            }
            Spacer(minLength: 0)
            Button("小") {
                library.fontSize = max(15, library.fontSize - 1)
                library.persistPreferences()
            }
            .font(.subheadline)
            .foregroundStyle(Palette.muted)
            .accessibilityLabel("缩小字号")
            Button("大") {
                library.fontSize = min(24, library.fontSize + 1)
                library.persistPreferences()
            }
            .font(.subheadline)
            .foregroundStyle(Palette.ink)
            .accessibilityLabel("放大字号")
        }
    }

    @ViewBuilder
    private var languageBody: some View {
        if library.language == .both {
            let layout = horizontalSizeClass == .regular
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 12))
                : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            layout {
                languageCard(title: "中文", language: .zh)
                languageCard(title: "English", language: .en)
            }
        } else {
            sentenceBlock(language: library.language)
                .padding(16)
                .paperCard()
        }
    }

    private func languageCard(title: String, language: ReadingLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.accent)
            sentenceBlock(language: language)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard()
    }

    private func sentenceBlock(language: ReadingLanguage) -> some View {
        let sentences = library.sentences(for: paper, language: language)
        let pinned = library.pins[paper.id] ?? []
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(sentences.enumerated()), id: \.offset) { index, sentence in
                let key = "\(language.rawValue):\(index)"
                Text(sentence)
                    .font(ReadingFont.body(library.fontSize))
                    .foregroundStyle(Palette.ink)
                    .lineSpacing(7)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 3)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(pinned.contains(key) ? Palette.pin : Color.clear, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .onTapGesture {
                        library.togglePin(paperID: paper.id, key: key)
                    }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(sentence)
            }
        }
    }

    private var links: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("原文")
            FlowLinks(links: paper.links)
        }
    }

    private var actions: some View {
        HStack(spacing: 8) {
            actionButton(library.saved.contains(paper.id) ? "已收藏" : "收藏", on: library.saved.contains(paper.id)) {
                library.toggleSaved(paper.id)
            }
            actionButton(library.later.contains(paper.id) ? "已标稍后" : "稍后读", on: library.later.contains(paper.id)) {
                library.toggleLater(paper.id)
            }
            if let url = URL(string: paper.notionUrl) {
                Link("Notion", destination: url)
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .foregroundStyle(Palette.ink)
                    .background(Palette.card, in: Capsule())
                    .overlay(Capsule().stroke(Palette.line, lineWidth: 1))
            }
            Spacer(minLength: 0)
        }
    }

    private var noteEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("笔记")
            TextEditor(text: $note)
                .font(.body)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 110)
                .padding(10)
                .paperCard()
                .onChange(of: note) { _, newValue in
                    library.setNote(paper.id, newValue)
                }
        }
    }

    @ViewBuilder
    private var related: some View {
        let items = library.related(to: paper)
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("相关条目")
                ForEach(items) { item in
                    NavigationLink(value: item.id) {
                        Text(item.readingTitle)
                            .font(.subheadline)
                            .foregroundStyle(Palette.ink)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .paperCard()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Palette.accent)
            .tracking(0.6)
    }

    private func actionButton(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundStyle(on ? Color.white : Palette.ink)
            .background(on ? Palette.accent : Palette.card, in: Capsule())
            .overlay(Capsule().stroke(on ? Palette.accent : Palette.line, lineWidth: 1))
    }
}

struct FlowLinks: View {
    let links: [PaperLink]

    var body: some View {
        ChipFlow(spacing: 8) {
            ForEach(links.filter { $0.href.hasPrefix("http") }) { link in
                if let url = URL(string: link.href) {
                    Link(link.label, destination: url)
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(Palette.ink)
                        .background(Palette.card, in: Capsule())
                        .overlay(Capsule().stroke(Palette.line, lineWidth: 1))
                }
            }
        }
    }
}

struct ChipFlow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
