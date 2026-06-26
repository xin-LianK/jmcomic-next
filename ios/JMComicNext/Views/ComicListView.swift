import SwiftUI

struct ComicListView: View {
    let title: String
    @StateObject private var viewModel: ComicListViewModel

    init(title: String, mode: ComicListMode, seed: [ComicSummary] = []) {
        self.title = title
        _viewModel = StateObject(wrappedValue: ComicListViewModel(mode: mode, seed: seed))
    }

    var body: some View {
        ZStack {
            JMBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(title)
                        .font(JMDesign.display(30, weight: .black))
                        .foregroundStyle(JMDesign.paper)
                        .fixedSize(horizontal: false, vertical: true)

                    if let error = viewModel.errorMessage {
                        ErrorBanner(message: error) {
                            Task { await viewModel.load(reset: viewModel.currentPage == 0) }
                        }
                    }

                    LazyVGrid(columns: ComicGridLayout.columns, spacing: 12) {
                        ForEach(viewModel.comics) { comic in
                            NavigationLink(value: comic.id) {
                                ComicTile(comic: comic, accent: JMDesign.teal)
                            }
                            .buttonStyle(.plain)
                            .onAppear {
                                if comic.id == viewModel.comics.last?.id, viewModel.hasMore {
                                    Task { await viewModel.load() }
                                }
                            }
                        }

                        if viewModel.isLoading {
                            ProgressView()
                                .tint(JMDesign.teal)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 22)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Int.self) { id in
            ComicDetailView(comicID: id)
        }
        .task {
            if viewModel.currentPage == 0, viewModel.hasMore {
                await viewModel.load()
            }
        }
    }
}
