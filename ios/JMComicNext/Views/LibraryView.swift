import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var library: LocalLibraryStore

    var body: some View {
        NavigationStack {
            ZStack {
                JMBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("书架")
                                .font(JMDesign.display(30, weight: .black))
                                .foregroundStyle(JMDesign.paper)
                            Text("继续阅读和收藏本本。")
                                .font(JMDesign.body(13, weight: .semibold))
                                .foregroundStyle(JMDesign.porcelain.opacity(0.68))
                        }

                        if !library.readingProgress.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("继续阅读")
                                    .font(JMDesign.display(22, weight: .heavy))
                                    .foregroundStyle(JMDesign.paper)
                                ForEach(library.readingProgress) { progress in
                                    NavigationLink {
                                        ComicDetailView(comicID: progress.comicID)
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: "play.circle.fill")
                                                .foregroundStyle(JMDesign.teal)
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(progress.comicName)
                                                    .font(JMDesign.body(14, weight: .bold))
                                                    .foregroundStyle(JMDesign.paper)
                                                    .lineLimit(2)
                                                Text(progress.chapterName)
                                                    .font(JMDesign.code(11, weight: .bold))
                                                    .foregroundStyle(JMDesign.porcelain.opacity(0.62))
                                            }
                                            Spacer()
                                        }
                                        .padding(.vertical, 8)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .jmPanel(tint: JMDesign.teal)
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Text("收藏")
                                .font(JMDesign.display(22, weight: .heavy))
                                .foregroundStyle(JMDesign.paper)

                            if library.favorites.isEmpty {
                                Text("还没有收藏。")
                                    .font(JMDesign.body(14, weight: .semibold))
                                    .foregroundStyle(JMDesign.porcelain.opacity(0.62))
                            } else {
                                LazyVGrid(columns: ComicGridLayout.columns, spacing: 12) {
                                    ForEach(library.favorites) { favorite in
                                        NavigationLink {
                                            ComicDetailView(comicID: favorite.id)
                                        } label: {
                                            ComicTile(comic: favorite.summary, accent: JMDesign.vermilion)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("书架")
        }
    }
}
