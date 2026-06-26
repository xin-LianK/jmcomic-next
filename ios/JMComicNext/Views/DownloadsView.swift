import SwiftUI

struct DownloadsView: View {
    @EnvironmentObject private var library: LocalLibraryStore

    var body: some View {
        NavigationStack {
            ZStack {
                JMBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("下载")
                                .font(JMDesign.display(30, weight: .black))
                                .foregroundStyle(JMDesign.paper)
                            Text("同一本子自动归在一起。")
                                .font(JMDesign.body(13, weight: .semibold))
                                .foregroundStyle(JMDesign.porcelain.opacity(0.68))
                        }

                        if library.downloads.isEmpty {
                            Text("暂无下载任务。")
                                .font(JMDesign.body(14, weight: .bold))
                                .foregroundStyle(JMDesign.porcelain.opacity(0.62))
                                .jmPanel(tint: JMDesign.cobalt)
                        } else {
                            ForEach(library.downloads) { comic in
                                DownloadGroupView(comic: comic)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("下载")
        }
    }
}

private struct DownloadGroupView: View {
    let comic: DownloadedComic
    @State private var expanded = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                    expanded.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(comic.name)
                            .font(JMDesign.body(15, weight: .bold))
                            .foregroundStyle(JMDesign.paper)
                            .lineLimit(2)
                        Text("\(comic.status.title) · \(Int(comic.progress * 100))% · \(comic.chapters.count) 章")
                            .font(JMDesign.code(11, weight: .bold))
                            .foregroundStyle(JMDesign.porcelain.opacity(0.62))
                    }
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(JMDesign.teal)
                }
            }
            .buttonStyle(.plain)

            ProgressView(value: comic.progress)
                .tint(JMDesign.teal)

            if expanded {
                ForEach(Array(comic.chapters.enumerated()), id: \.element.id) { index, chapter in
                    if chapter.status == .complete {
                        NavigationLink {
                            ReaderView(
                                comicID: comic.id,
                                title: comic.name,
                                chapters: comic.chapters.map { ComicChapter(id: $0.chapterID, name: $0.name, sort: $0.sort) },
                                chapterIndex: index,
                                localChapterPaths: Dictionary(uniqueKeysWithValues: comic.chapters.map { ($0.chapterID, $0.localPaths) })
                            )
                        } label: {
                            DownloadChapterRow(chapter: chapter)
                        }
                        .buttonStyle(.plain)
                    } else {
                        DownloadChapterRow(chapter: chapter)
                    }
                }
            }
        }
        .jmPanel(tint: comic.status == .failed ? JMDesign.vermilion : JMDesign.cobalt)
    }
}

private struct DownloadChapterRow: View {
    let chapter: DownloadedChapter

    var body: some View {
        HStack {
            Text(chapter.name)
                .font(JMDesign.body(14, weight: .semibold))
                .foregroundStyle(JMDesign.paper)
            Spacer()
            Text(chapter.status.title)
                .font(JMDesign.code(11, weight: .bold))
                .foregroundStyle(chapter.status == .complete ? JMDesign.teal : JMDesign.amber)
        }
        .padding(.vertical, 7)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(JMDesign.porcelain.opacity(0.1))
                .frame(height: 1)
        }
    }
}
