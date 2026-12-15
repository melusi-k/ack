import SwiftUI

/// The A+ member card the reference app shows at the top of Account.
///
/// The card is real; the points are not. Points come from the customer account, which this app does
/// not have yet, so the card says so rather than showing a zero that reads like a real balance.
struct AListCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize == .accessibility5 {
                VStack(alignment: .leading, spacing: 4) {
                    Text("A-List").font(.headline)
                    Text("Not signed in").font(.footnote)
                }
                .foregroundStyle(BrandTokens.Palette.onAccent)
                .fixedSize(horizontal: false, vertical: true)
            } else {
                standardCard
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BrandTokens.ColorRole.accent, in: RoundedRectangle(cornerRadius: BrandTokens.Radius.large))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("A-List member card. Not signed in. Points are not shown until A-List sign-in is available.")
    }

    private var standardCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                Text("A+")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(BrandTokens.Palette.onAccent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(BrandTokens.Palette.onAccent.opacity(0.18), in: RoundedRectangle(cornerRadius: BrandTokens.Radius.small))
                Spacer(minLength: 8)
                Text("NOT SIGNED IN")
                    .font(BrandTokens.Typography.caption.weight(.semibold))
                    .foregroundStyle(BrandTokens.Palette.onAccent.opacity(0.85))
            }

            Text("A-List member card")
                .font(BrandTokens.Typography.section)
                .foregroundStyle(BrandTokens.Palette.onAccent)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Points")
                    .font(BrandTokens.Typography.caption)
                    .foregroundStyle(BrandTokens.Palette.onAccent.opacity(0.85))
                Text("—")
                    .font(BrandTokens.Typography.title)
                    .foregroundStyle(BrandTokens.Palette.onAccent)
            }

            Text("Your points show here once A-List sign-in is available.")
                .font(BrandTokens.Typography.caption)
                .foregroundStyle(BrandTokens.Palette.onAccent.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
