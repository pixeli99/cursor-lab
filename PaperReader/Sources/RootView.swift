import SwiftUI

struct RootView: View {
    @EnvironmentObject private var library: PaperLibrary
    @State private var tab: LibraryTab = .today

    var body: some View {
        TabView(selection: $tab) {
            PaperBrowser(tab: .today)
                .tabItem { Label("今日", systemImage: "sun.max") }
                .tag(LibraryTab.today)
            PaperBrowser(tab: .library)
                .tabItem { Label("文库", systemImage: "books.vertical") }
                .tag(LibraryTab.library)
            PaperBrowser(tab: .saved)
                .tabItem { Label("收藏", systemImage: "bookmark") }
                .tag(LibraryTab.saved)
        }
        .toolbarBackground(Palette.paper, for: .tabBar)
    }
}

enum LibraryTab: String, Hashable {
    case today
    case library
    case saved

    var title: String {
        switch self {
        case .today: return "今日"
        case .library: return "文库"
        case .saved: return "收藏"
        }
    }
}

struct PaperBrowser: View {
    @EnvironmentObject private var library: PaperLibrary
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let tab: LibraryTab
    @State private var selectedID: String?
    @State private var path: [String] = []

    private var papers: [Paper] {
        switch tab {
        case .today: return library.todayPapers
        case .library: return library.libraryPapers
        case .saved: return library.savedPapers
        }
    }

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                NavigationSplitView {
                    listColumn
                        .navigationTitle(tab.title)
                        .navigationBarTitleDisplayMode(.inline)
                        .navigationSplitViewColumnWidth(min: 300, ideal: 360, max: 420)
                } detail: {
                    NavigationStack {
                        if let selectedID, let paper = library.paper(id: selectedID) {
                            ReaderView(paper: paper)
                                .navigationDestination(for: String.self) { id in
                                    if let related = library.paper(id: id) {
                                        ReaderView(paper: related)
                                    }
                                }
                        } else {
                            emptyDetail
                        }
                    }
                }
            } else {
                NavigationStack(path: $path) {
                    listColumn
                        .navigationTitle(tab.title)
                        .navigationBarTitleDisplayMode(.large)
                        .navigationDestination(for: String.self) { id in
                            if let paper = library.paper(id: id) {
                                ReaderView(paper: paper)
                            }
                        }
                }
            }
        }
        .searchable(text: $library.query, prompt: "搜标题、摘要、arXiv 编号")
        .onChange(of: library.query) { _, newValue in
            if !newValue.isEmpty {
                library.filter = .all
            }
        }
        .onChange(of: horizontalSizeClass) { _, newValue in
            if newValue == .regular {
                selectedID = path.last ?? selectedID ?? library.lastOpenedID
            } else if let selectedID {
                path = [selectedID]
            }
        }
    }

    private var emptyDetail: some View {
        VStack(spacing: 10) {
            Text("选一篇开始读")
                .font(ReadingFont.title(28))
                .foregroundStyle(Palette.ink)
            Text("左边是目录，右边是正文。")
                .font(.subheadline)
                .foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.paper)
    }

    private var listColumn: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)

                FilterBar()

                if tab == .today, library.query.isEmpty, let last = library.lastOpened {
                    continueCard(last)
                }

                if papers.isEmpty {
                    Text("这里还没有条目。")
                        .font(.subheadline)
                        .foregroundStyle(Palette.muted)
                        .padding(.top, 8)
                } else {
                    ForEach(papers) { paper in
                        paperRow(paper)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 28)
            .padding(.trailing, horizontalSizeClass == .regular ? 0 : 76)
        }
        .background(Palette.paper)
        .toolbarBackground(Palette.paper, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    private var subtitle: String {
        switch tab {
        case .today:
            return "\(library.latestDay) · \(papers.count) 篇"
        case .library:
            return "共 \(library.papers.count) 篇，当前显示 \(papers.count) 篇"
        case .saved:
            return "收藏、稍后读和写过笔记的条目"
        }
    }

    private func continueCard(_ paper: Paper) -> some View {
        Button {
            open(paper)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("继续")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                Text(paper.readingTitle)
                    .font(.subheadline)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .paperCard()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("继续阅读 \(paper.readingTitle)")
    }

    @ViewBuilder
    private func paperRow(_ paper: Paper) -> some View {
        if horizontalSizeClass == .regular {
            Button {
                selectedID = paper.id
            } label: {
                PaperRow(paper: paper, selected: selectedID == paper.id)
            }
            .buttonStyle(.plain)
        } else {
            NavigationLink(value: paper.id) {
                PaperRow(paper: paper, selected: false)
            }
            .buttonStyle(.plain)
        }
    }

    private func open(_ paper: Paper) {
        if horizontalSizeClass == .regular {
            selectedID = paper.id
        } else {
            path = [paper.id]
        }
    }
}

struct FilterBar: View {
    @EnvironmentObject private var library: PaperLibrary

    var body: some View {
        ChipFlow(spacing: 8) {
            ForEach(LibraryFilter.allCases) { filter in
                let selected = library.filter == filter
                Button(filter.rawValue) {
                    library.filter = filter
                }
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .foregroundStyle(selected ? Palette.paper : Palette.ink)
                .background(selected ? Palette.ink : Palette.card, in: Capsule())
                .overlay(Capsule().stroke(selected ? Palette.ink : Palette.line, lineWidth: 1))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

struct PaperRow: View {
    @EnvironmentObject private var library: PaperLibrary
    let paper: Paper
    var selected = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(paper.topic)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Palette.accent)
                Spacer()
                Text(paper.day)
                    .font(.caption)
                    .foregroundStyle(Palette.muted)
            }
            Text(paper.readingTitle)
                .font(ReadingFont.title(20))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Text(paper.summaryZh.isEmpty ? paper.summary : paper.summaryZh)
                .font(.subheadline)
                .foregroundStyle(Palette.muted)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            HStack(spacing: 8) {
                Text(paper.arxivId.map { "arXiv \($0)" } ?? "讨论")
                    .font(.caption)
                    .foregroundStyle(Palette.muted)
                Spacer()
                if library.saved.contains(paper.id) { badge("收藏") }
                if library.later.contains(paper.id) { badge("稍后") }
                if library.read.contains(paper.id) { badge("已读") }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard(selected: selected)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(paper.readingTitle)
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .foregroundStyle(Palette.accent)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Palette.accentSoft, in: Capsule())
    }
}
