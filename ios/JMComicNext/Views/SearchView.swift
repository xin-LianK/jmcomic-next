import SwiftUI

struct SearchView: View {
    @StateObject private var viewModel: SearchViewModel
    private let pageTitle: String

    init(initialQuery: String = "", pageTitle: String = "检索频道") {
        _viewModel = StateObject(wrappedValue: SearchViewModel(initialQuery: initialQuery))
        self.pageTitle = pageTitle
    }

    var body: some View {
        NavigationStack {
            ZStack {
                JMBackground()
                VStack(spacing: 12) {
                    searchHeader

                    Picker("排序", selection: $viewModel.order) {
                        ForEach(SearchOrder.allCases) { order in
                            Text(order.title).tag(order)
                        }
                    }
                    .pickerStyle(.segmented)
                    .tint(JMDesign.teal)
                    .onChange(of: viewModel.order) { _ in
                        Task { await viewModel.submit(reset: true) }
                    }

                    if let error = viewModel.errorMessage {
                        ErrorBanner(message: error) {
                            Task { await viewModel.submit(reset: viewModel.currentPage == 0) }
                        }
                    }

                    ScrollView {
                        LazyVGrid(columns: ComicGridLayout.columns, spacing: 12) {
                            ForEach(viewModel.results) { comic in
                                NavigationLink(value: comic.id) {
                                    ComicTile(comic: comic, accent: JMDesign.teal)
                                }
                                .buttonStyle(.plain)
                                .onAppear {
                                    if comic.id == viewModel.results.last?.id, viewModel.hasMore {
                                        Task { await viewModel.submit(reset: false) }
                                    }
                                }
                            }

                            if viewModel.isLoading, !viewModel.results.isEmpty {
                                ProgressView()
                                    .tint(JMDesign.teal)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                            }
                        }
                        .padding(.bottom, 24)
                    }
                }
                .padding(.horizontal, 16)
            }
            .navigationDestination(for: Int.self) { id in
                ComicDetailView(comicID: id)
            }
            .task {
                if !viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                   viewModel.results.isEmpty {
                    await viewModel.submit(reset: true)
                }
            }
        }
    }

    private var searchHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(pageTitle)
                .font(JMDesign.display(30, weight: .black))
                .foregroundStyle(JMDesign.paper)

            Text("按标题、作者、标签直接捕捉结果。")
                .font(JMDesign.body(13, weight: .semibold))
                .foregroundStyle(JMDesign.porcelain.opacity(0.68))

            HStack(spacing: 10) {
                TextField("输入漫画、作者或标签", text: $viewModel.query)
                    .font(JMDesign.body(16, weight: .medium))
                    .foregroundStyle(JMDesign.paper)
                    .tint(JMDesign.teal)
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                    .onSubmit { Task { await viewModel.submit(reset: true) } }

                Button {
                    Task { await viewModel.submit(reset: true) }
                } label: {
                    Image(systemName: viewModel.isLoading ? "hourglass" : "arrow.right")
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 42, height: 42)
                        .background(JMDesign.teal)
                        .foregroundStyle(JMDesign.ink)
                        .clipShape(Circle())
                }
                .disabled(viewModel.isLoading)
            }
            .padding(8)
            .background(JMDesign.panel.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(JMDesign.teal.opacity(0.58), lineWidth: 1.1)
            )
        }
        .padding(.top, 8)
    }
}
