import SwiftUI

/// The home screen's pill row: the tabs that lead somewhere real.
///
/// Home is drawn as the selected pill and is not a tap: it is the screen the row sits on. For You
/// pushes the app's own For You screen, and the rest push the catalogue on the store's own
/// collection, which is the same screen a department tile opens.
struct HomePillRow: View {
    var tabs: [HomeTab] = HomeTab.allCases

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(tabs) { tab in
                    switch tab.destination {
                    case .none:
                        pill(tab.title, isSelected: true)
                            .accessibilityAddTraits(.isSelected)
                    case .forYou:
                        NavigationLink(value: HomeRoute.forYou) {
                            pill(tab.title, isSelected: false)
                        }
                        .buttonStyle(.plain)
                    case .collection(let handle):
                        NavigationLink(value: ShopRoute.catalogue(handle: handle)) {
                            pill(tab.title, isSelected: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home-pills")
    }

    private func pill(_ title: String, isSelected: Bool) -> some View {
        Text(title)
            .font(BrandTokens.Typography.label)
            .foregroundStyle(isSelected ? BrandTokens.ColorRole.onAction : BrandTokens.ColorRole.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? BrandTokens.ColorRole.actionFill : BrandTokens.ColorRole.surfaceRaised)
            .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.pill))
    }
}

#Preview {
    NavigationStack {
        HomePillRow()
    }
}
