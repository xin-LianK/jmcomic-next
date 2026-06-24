import SwiftUI

struct ExploreView: View {
    @StateObject private var viewModel = ExploreViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                JMBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 26) {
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
                    .padding(.bottom, 28)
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
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(JMDesign.teal)
                    Text("JM")
                        .font(JMDesign.code(18, weight: .black))
                        .foregroundStyle(JMDesign.ink)
                }
                .frame(width: 54, height: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text("SIGNAL ONLINE")
                        .font(JMDesign.code(11, weight: .bold))
                        .tracking(2.4)
                        .foregroundStyle(JMDesign.olive)
                    Text("JMcomic Next")
                        .font(JMDesign.display(22, weight: .heavy))
                        .foregroundStyle(JMDesign.paper)
                }

                Spacer()

                Image(systemName: "bolt.horizontal.circle.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(JMDesign.vermilion)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("热区扫描")
                    .font(JMDesign.display(46, weight: .black))
                    .foregroundStyle(JMDesign.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Text("快速进入推荐、搜索和连续阅读。")
                    .font(JMDesign.body(15, weight: .semibold))
                    .foregroundStyle(JMDesign.porcelain.opacity(0.68))
            }
        }
        .padding(.top, 16)
    }
}

private struct HomeSectionView: View {
    let section: HomeSectionResponse
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(section.title)
                    .font(JMDesign.display(24, weight: .heavy))
                    .foregroundStyle(JMDesign.paper)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(accent)
                        .frame(width: 7, height: 7)
                    Text(section.type.uppercased())
                        .font(JMDesign.code(10, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(accent)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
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
}
