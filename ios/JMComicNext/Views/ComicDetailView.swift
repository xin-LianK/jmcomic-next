import SwiftUI

struct ComicDetailView: View {
    let comicID: Int
    @EnvironmentObject private var api: JMAPIClient
    @EnvironmentObject private var library: LocalLibraryStore
    @StateObject private var viewModel = ComicDetailViewModel()

    var body: some View {
        ZStack {
            JMBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if viewModel.isLoading {
                        LoadingStrip()
                    }

                    if let error = viewModel.errorMessage {
                        ErrorBanner(message: error) {
                            Task { await viewModel.load(id: comicID) }
                        }
                    }

                    if let comic = viewModel.comic {
                        detailContent(comic)
                    }
                }
                .padding(18)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load(id: comicID) }
    }

    private func detailContent(_ comic: ComicDetail) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Text(comic.name)
                    .font(JMDesign.display(38, weight: .black))
                    .foregroundStyle(JMDesign.paper)
                    .fixedSize(horizontal: false, vertical: true)

                Text(comic.authorLine)
                    .font(JMDesign.body(15, weight: .semibold))
                    .foregroundStyle(JMDesign.teal)
            }

            HStack(spacing: 10) {
                StatPill(value: "\(comic.totalViews)", label: "阅读", tint: JMDesign.cobalt)
                StatPill(value: "\(comic.likes)", label: "喜欢", tint: JMDesign.vermilion)
                StatPill(value: "\(comic.commentTotal)", label: "评论", tint: JMDesign.olive)
            }

            Text(comic.description)
                .font(JMDesign.body(15))
                .lineSpacing(4)
                .foregroundStyle(JMDesign.porcelain.opacity(0.82))
                .jmPanel(tint: JMDesign.teal)

            TagCloud(tags: comic.tags + comic.actors + comic.works)

            VStack(spacing: 10) {
                NavigationLink {
                    ReaderView(
                        comicID: comic.id,
                        title: comic.name,
                        chapters: comic.series,
                        chapterIndex: library.progress(for: comic.id)?.chapterIndex ?? 0
                    )
                } label: {
                    HStack {
                        Text(library.progress(for: comic.id) == nil ? "开始阅读" : "继续阅读")
                            .font(JMDesign.body(17, weight: .bold))
                        Spacer()
                        Image(systemName: "play.fill")
                    }
                    .padding(16)
                    .background(
                        LinearGradient(
                            colors: [JMDesign.teal, JMDesign.olive],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundStyle(JMDesign.ink)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                HStack(spacing: 10) {
                    Button {
                        library.toggleFavorite(comic)
                    } label: {
                        Label(library.isFavorite(comic.id) ? "已收藏" : "收藏", systemImage: library.isFavorite(comic.id) ? "heart.fill" : "heart")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(JMDesign.vermilion)

                    Button {
                        library.startDownload(comic: comic, api: api)
                    } label: {
                        Label(library.downloadedComic(for: comic.id)?.status.title ?? "下载", systemImage: "arrow.down.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(JMDesign.cobalt)
                }
            }

            if !comic.series.isEmpty {
                ChapterList(chapters: comic.series, comic: comic)
            }

            if !comic.relatedComics.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("相关作品")
                        .font(JMDesign.display(24, weight: .bold))
                        .foregroundStyle(JMDesign.paper)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(comic.relatedComics) { related in
                                NavigationLink(value: related.id) {
                                    ComicTile(comic: related, accent: JMDesign.cobalt)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
        .navigationDestination(for: Int.self) { id in
            ComicDetailView(comicID: id)
        }
    }
}

private struct StatPill: View {
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(JMDesign.display(17, weight: .bold))
                .foregroundStyle(JMDesign.paper)
            Text(label)
                .font(JMDesign.code(11, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(tint, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct TagCloud: View {
    let tags: [String]

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(Array(Set(tags)).sorted(), id: \.self) { tag in
                NavigationLink {
                    SearchView(initialQuery: tag, pageTitle: tag)
                } label: {
                    Text(tag)
                        .font(JMDesign.code(12, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(JMDesign.rail)
                        .foregroundStyle(JMDesign.porcelain)
                        .overlay(Capsule().stroke(JMDesign.teal.opacity(0.35), lineWidth: 1))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct ChapterList: View {
    let chapters: [ComicChapter]
    let comic: ComicDetail

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("章节")
                .font(JMDesign.display(24, weight: .bold))
                .foregroundStyle(JMDesign.paper)
            ForEach(Array(chapters.enumerated()), id: \.element.id) { index, chapter in
                NavigationLink {
                    ReaderView(comicID: comic.id, title: comic.name, chapters: chapters, chapterIndex: index)
                } label: {
                    HStack {
                        Text(chapter.directoryTitle(index: index, comicTitle: comic.name))
                            .font(JMDesign.body(15, weight: .semibold))
                            .foregroundStyle(JMDesign.paper)
                        Spacer()
                        if let sort = chapter.sort, !sort.isEmpty {
                            Text(sort)
                                .font(JMDesign.code(12, weight: .bold))
                                .foregroundStyle(JMDesign.amber)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, 10)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(JMDesign.porcelain.opacity(0.12))
                        .frame(height: 1)
                }
            }
        }
        .jmPanel()
    }
}
