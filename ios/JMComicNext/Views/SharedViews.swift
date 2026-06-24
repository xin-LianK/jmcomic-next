import SwiftUI

struct ComicTile: View {
    let comic: ComicSummary
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            ZStack(alignment: .topTrailing) {
                cover
                    .frame(width: 164, height: 218)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(accent.opacity(0.75), lineWidth: 1.1)
                    )
                    .shadow(color: accent.opacity(0.24), radius: 16, x: 0, y: 10)

                Text(String(format: "%06d", comic.id))
                    .font(JMDesign.code(10, weight: .black))
                    .tracking(1.2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(accent)
                    .foregroundStyle(JMDesign.ink)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .padding(8)
            }

            Text(comic.name)
                .font(JMDesign.body(15, weight: .bold))
                .foregroundStyle(JMDesign.paper)
                .lineLimit(2)
                .frame(width: 164, alignment: .leading)

            Text(comic.author)
                .font(JMDesign.code(11, weight: .semibold))
                .foregroundStyle(JMDesign.porcelain.opacity(0.56))
                .lineLimit(1)
                .frame(width: 164, alignment: .leading)
        }
        .padding(10)
        .background(JMDesign.panel.opacity(0.58))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private var cover: some View {
        if let url = comic.imageURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                case .failure:
                    coverFallback
                case .empty:
                    coverSkeleton
                @unknown default:
                    coverSkeleton
                }
            }
        } else {
            coverFallback
        }
    }

    private var coverSkeleton: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [accent.opacity(0.2), JMDesign.rail, JMDesign.ink],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(ProgressView().tint(accent))
    }

    private var coverFallback: some View {
        ZStack {
            Rectangle()
                .fill(JMDesign.ink)
            VStack(alignment: .leading, spacing: 8) {
                Text("JM")
                    .font(JMDesign.code(31, weight: .black))
                Text(comic.name)
                    .font(JMDesign.body(13, weight: .bold))
                    .lineLimit(5)
            }
            .foregroundStyle(JMDesign.paper)
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct LoadingStrip: View {
    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
                .tint(JMDesign.teal)
            Text("加载中")
                .font(JMDesign.body(14, weight: .bold))
                .foregroundStyle(JMDesign.paper)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .jmPanel(tint: JMDesign.cobalt)
    }
}

struct ErrorBanner: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(JMDesign.vermilion)
            Text(message)
                .font(JMDesign.body(13, weight: .semibold))
                .foregroundStyle(JMDesign.paper)
                .lineLimit(3)
            Spacer()
            Button("重试", action: retry)
                .font(JMDesign.body(12, weight: .bold))
                .foregroundStyle(JMDesign.teal)
        }
        .jmPanel(tint: JMDesign.vermilion)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth {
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
            if x + size.width > bounds.maxX {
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
