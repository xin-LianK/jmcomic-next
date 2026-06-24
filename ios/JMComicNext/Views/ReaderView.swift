import SwiftUI

struct ReaderView: View {
    let comicID: Int
    let title: String
    @StateObject private var viewModel = ReaderViewModel()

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
                        Task { await viewModel.load(id: comicID) }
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
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task { await viewModel.load(id: comicID) }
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
