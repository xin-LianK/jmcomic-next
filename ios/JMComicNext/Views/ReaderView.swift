import SwiftUI

struct ReaderView: View {
    let comicID: Int
    let title: String
    var chapters: [ComicChapter] = []
    var chapterIndex: Int = 0
    var localChapterPaths: [Int: [String]] = [:]

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var library: LocalLibraryStore
    @StateObject private var viewModel = ReaderViewModel()
    @State private var currentIndex: Int
    @State private var controlsVisible = false
    @State private var showsDirectory = false

    init(
        comicID: Int,
        title: String,
        chapters: [ComicChapter] = [],
        chapterIndex: Int = 0,
        localChapterPaths: [Int: [String]] = [:]
    ) {
        self.comicID = comicID
        self.title = title
        self.chapters = chapters.isEmpty ? [ComicChapter(id: comicID, name: "本篇", sort: "1")] : chapters
        self.chapterIndex = min(max(chapterIndex, 0), max(self.chapters.count - 1, 0))
        self.localChapterPaths = localChapterPaths
        _currentIndex = State(initialValue: self.chapterIndex)
    }

    private var currentChapter: ComicChapter {
        chapters[min(max(currentIndex, 0), chapters.count - 1)]
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if viewModel.isLoading {
                ProgressView()
                    .tint(.white)
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 12) {
                    Text(error)
                        .font(JMDesign.body(15, weight: .semibold))
                        .foregroundStyle(.white)
                    Button("重试") {
                        Task { await loadCurrentChapter(force: true) }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(24)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(viewModel.imageURLs.enumerated()), id: \.offset) { index, url in
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFit()
                                        .frame(maxWidth: .infinity)
                                case .failure:
                                    ReaderPlaceholder(index: index)
                                case .empty:
                                    ReaderLoadingPage(index: index)
                                @unknown default:
                                    ReaderLoadingPage(index: index)
                                }
                            }
                        }
                    }
                }
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.88)) {
                        controlsVisible.toggle()
                    }
                }
            }

            if controlsVisible {
                ReaderControls(
                    title: readerTitle,
                    canGoPrevious: currentIndex > 0,
                    canGoNext: currentIndex < chapters.count - 1,
                    onClose: { dismiss() },
                    onPrevious: { moveChapter(by: -1) },
                    onDirectory: { showsDirectory = true },
                    onNext: { moveChapter(by: 1) }
                )
                .transition(.opacity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .statusBar(hidden: !controlsVisible)
        .task { await loadCurrentChapter(force: false) }
        .sheet(isPresented: $showsDirectory) {
            ChapterDirectorySheet(chapters: chapters, currentIndex: currentIndex) { index in
                currentIndex = index
                showsDirectory = false
                Task { await loadCurrentChapter(force: true) }
            }
        }
    }

    private func moveChapter(by delta: Int) {
        let next = currentIndex + delta
        guard chapters.indices.contains(next) else { return }
        currentIndex = next
        Task { await loadCurrentChapter(force: true) }
    }

    private func loadCurrentChapter(force: Bool) async {
        let chapter = currentChapter
        let localURLs = localChapterPaths[chapter.id]?.compactMap { URL(fileURLWithPath: $0) }
        await viewModel.load(id: chapter.id, localURLs: localURLs, force: force)
        let detail = ComicDetail.progressShell(id: comicID, name: title)
        library.updateProgress(comic: detail, chapter: chapter, chapterIndex: currentIndex)
    }

    private var readerTitle: String {
        return "\(currentChapter.displayName) - \(title)"
    }
}

private struct ReaderControls: View {
    let title: String
    let canGoPrevious: Bool
    let canGoNext: Bool
    let onClose: () -> Void
    let onPrevious: () -> Void
    let onDirectory: () -> Void
    let onNext: () -> Void

    var body: some View {
        VStack {
            HStack(spacing: 12) {
                Button(action: onClose) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .frame(width: 38, height: 38)
                        .background(.black.opacity(0.72))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white)

                Text(title)
                    .font(JMDesign.body(15, weight: .bold))
                    .lineLimit(2)
                    .foregroundStyle(.white)

                Spacer()
            }
            .padding(.top, 12)
            .padding(.horizontal, 14)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [.black.opacity(0.78), .black.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea(edges: .top)
            )

            Spacer()
            HStack(spacing: 14) {
                Button(action: onPrevious) {
                    Label("上一章", systemImage: "chevron.left")
                }
                .disabled(!canGoPrevious)

                Button(action: onDirectory) {
                    Label("目录", systemImage: "list.bullet")
                }

                Button(action: onNext) {
                    Label("下一章", systemImage: "chevron.right")
                }
                .disabled(!canGoNext)
            }
            .font(JMDesign.body(14, weight: .bold))
            .buttonStyle(.borderedProminent)
            .tint(JMDesign.teal)
            .padding(14)
            .background(.black.opacity(0.72))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding(.bottom, 22)
        }
        .padding(.horizontal, 16)
    }
}

private struct ChapterDirectorySheet: View {
    let chapters: [ComicChapter]
    let currentIndex: Int
    let onSelect: (Int) -> Void

    var body: some View {
        NavigationStack {
            List(Array(chapters.enumerated()), id: \.element.id) { index, chapter in
                Button {
                    onSelect(index)
                } label: {
                    HStack {
                        Text(chapter.directoryTitle(index: index, comicTitle: ""))
                        Spacer()
                        if index == currentIndex {
                            Image(systemName: "checkmark")
                                .foregroundStyle(JMDesign.teal)
                        }
                    }
                }
            }
            .navigationTitle("目录")
        }
    }
}

private struct ReaderLoadingPage: View {
    let index: Int

    var body: some View {
        VStack(spacing: 10) {
            ProgressView()
                .tint(.white)
            Text(String(format: "%03d", index + 1))
                .font(JMDesign.body(12, weight: .bold))
                .foregroundStyle(.white.opacity(0.52))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 420)
        .background(Color.white.opacity(0.04))
    }
}

private struct ReaderPlaceholder: View {
    let index: Int

    var body: some View {
        Text("第 \(index + 1) 页加载失败")
            .font(JMDesign.body(13, weight: .bold))
            .foregroundStyle(.white.opacity(0.75))
            .frame(maxWidth: .infinity)
            .frame(height: 180)
            .background(Color.white.opacity(0.08))
    }
}

private extension ComicDetail {
    static func progressShell(id: Int, name: String) -> ComicDetail {
        ComicDetail(
            id: id,
            name: name,
            description: "",
            author: [],
            totalViews: 0,
            likes: 0,
            commentTotal: 0,
            tags: [],
            actors: [],
            works: [],
            isFavorite: false,
            liked: false,
            relatedList: [],
            series: [],
            seriesId: "",
            price: "",
            purchased: false
        )
    }
}
