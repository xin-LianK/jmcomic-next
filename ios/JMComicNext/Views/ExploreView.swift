import SwiftUI

struct ExploreView: View {
    @StateObject private var viewModel = ExploreViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                JMBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Masthead()

                        if viewModel.isLoading {
                            LoadingStrip()
                        }

                        if let error = viewModel.errorMessage {
                            ErrorBanner(message: error) {
                                Task { await viewModel.load() }
                            }
                        }

                        ForEach(Array(viewModel.sections.enumerated()), id: \.element.id) { index, section in
                            HomeSectionView(section: section, accent: accentColor(at: index))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 22)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.load() }
        }
    }

    private func accentColor(at index: Int) -> Color {
        [JMDesign.teal, JMDesign.vermilion, JMDesign.amber, JMDesign.olive, JMDesign.cobalt][index % 5]
    }
}

private struct Masthead: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(JMDesign.teal)
                    Text("JM")
                        .font(JMDesign.code(16, weight: .black))
                        .foregroundStyle(JMDesign.ink)
                }
                .frame(width: 44, height: 34)

                VStack(alignment: .leading, spacing: 2) {
                    Text("SIGNAL ONLINE")
                        .font(JMDesign.code(9, weight: .bold))
                        .tracking(1.9)
                        .foregroundStyle(JMDesign.olive)
                    Text("JMcomic Next")
                        .font(JMDesign.display(18, weight: .heavy))
                        .foregroundStyle(JMDesign.paper)
                }

                Spacer()

                Image(systemName: "bolt.horizontal.circle.fill")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(JMDesign.vermilion)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("热区扫描")
                    .font(JMDesign.display(30, weight: .black))
                    .foregroundStyle(JMDesign.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                Text("快速进入推荐、搜索和连续阅读。")
                    .font(JMDesign.body(13, weight: .semibold))
                    .foregroundStyle(JMDesign.porcelain.opacity(0.68))
            }
        }
        .padding(.top, 8)
    }
}

private struct HomeSectionView: View {
    let section: HomeSectionResponse
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(section.title)
                    .font(JMDesign.display(21, weight: .heavy))
                    .foregroundStyle(JMDesign.paper)
                Spacer()

                NavigationLink {
                    ComicListView(title: section.title, mode: moreMode, seed: section.comics)
                } label: {
                    HStack(spacing: 6) {
                        Text("更多")
                            .font(JMDesign.code(11, weight: .black))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .black))
                    }
                    .foregroundStyle(accent)
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(section.comics) { comic in
                        NavigationLink(value: comic.id) {
                            ComicTile(comic: comic, accent: accent)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .navigationDestination(for: Int.self) { id in
            ComicDetailView(comicID: id)
        }
    }

    private var moreMode: ComicListMode {
        if section.type == "hanman", !section.filterValue.isEmpty, !section.slug.isEmpty {
            return .week(categoryID: section.filterValue, typeID: section.slug)
        }
        let query = section.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return .search(query: query.isEmpty ? section.type : query)
    }
}
