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
                        .navigationSplitViewColumnWidth(min: 300, ideal: 360, max: 440)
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
                            ContentUnavailableView("选一篇开始读", systemImage: "book", description: Text("打开后左边是目录，右边是正文。"))
                        }
                    }
                }
            } else {
                NavigationStack(path: $path) {
                    listColumn
                        .navigationTitle(tab.title)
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

    private var listColumn: some View {
        List(selection: horizontalSizeClass == .regular ? $selectedID : nil) {
            Section {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .listRowSeparator(.hidden)
                FilterBar()
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
                    .listRowSeparator(.hidden)
            }

            if tab == .today, library.query.isEmpty, let last = library.lastOpened {
                Section("继续阅读") {
                    paperRow(last)
                }
            }

            Section {
                if papers.isEmpty {
                    Text("这里还没有条目。")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(papers) { paper in
                        paperRow(paper)
                    }
                }
            }
        }
        .listStyle(.plain)
        .safeAreaPadding()
        .safeAreaPadding(.trailing, horizontalSizeClass == .regular ? 0 : 56)
    }

    private var subtitle: String {
        switch tab {
        case .today:
            return "\(library.latestDay) · \(papers.count) 篇，来自 Notion 研究工作台"
        case .library:
            return "共 \(library.papers.count) 篇，当前显示 \(papers.count) 篇"
        case .saved:
            return "收藏、稍后读和写过笔记的条目"
        }
    }

    @ViewBuilder
    private func paperRow(_ paper: Paper) -> some View {
        let row = PaperRow(paper: paper)
        if horizontalSizeClass == .regular {
            row
                .tag(paper.id)
                .contentShape(Rectangle())
                .onTapGesture { selectedID = paper.id }
        } else {
            NavigationLink(value: paper.id) { row }
        }
    }
}

struct FilterBar: View {
    @EnvironmentObject private var library: PaperLibrary

    var body: some View {
        ChipFlow(spacing: 8) {
            ForEach(LibraryFilter.allCases) { filter in
                Button(filter.rawValue) {
                    library.filter = filter
                }
                .buttonStyle(.bordered)
                .tint(library.filter == filter ? Color.accentColor : Color.secondary)
                .accessibilityAddTraits(library.filter == filter ? .isSelected : [])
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

struct PaperRow: View {
    @EnvironmentObject private var library: PaperLibrary
    let paper: Paper

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(paper.topic)
                    .font(.caption)
                    .foregroundStyle(.tint)
                Spacer()
                Text(paper.runLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(paper.displayTitle)
                .font(.headline)
                .foregroundStyle(.primary)
            Text(paper.summaryZh.isEmpty ? paper.summary : paper.summaryZh)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3)
            HStack {
                Text(paper.arxivId.map { "arXiv:\($0)" } ?? "讨论")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if library.saved.contains(paper.id) { badge("收藏") }
                if library.later.contains(paper.id) { badge("稍后") }
                if library.read.contains(paper.id) { badge("已读") }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(paper.displayTitle)
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.tint.opacity(0.12), in: Capsule())
    }
}
