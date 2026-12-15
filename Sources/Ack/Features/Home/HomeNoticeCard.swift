import SwiftUI

/// A notice the home screen floats over its top right corner, in the reference app's shape: a small
/// card with an icon, one bold line, and a tap that opens the store collection the notice is about.
///
/// The words are handed in, never composed here. The card says what it was given and nothing else.
struct HomeNotice: Equatable, Sendable {
    /// The line shown on the card. The copy belongs to whoever set the notice.
    let message: String
    /// The store collection a tap opens, by handle.
    let collectionHandle: String
}

struct HomeNoticeCard: View {
    let notice: HomeNotice

    /// The card's widest point at the default text size. It grows with the reader's setting, so a
    /// large size wraps the line onto more rows instead of clipping it or pushing the card wider
    /// than the screen.
    @ScaledMetric(relativeTo: .caption) private var maxWidth: CGFloat = 190

    var body: some View {
        NavigationLink(value: ShopRoute.catalogue(handle: notice.collectionHandle)) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tint)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(.tint.opacity(0.12))
                    )
                Text(notice.message)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: maxWidth, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(BrandTokens.ColorRole.surface)
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home-notice")
    }
}
