import Observation
import SwiftUI

/// Where a tab's scroll view starts, so tapping the tab it is already on can take it back there.
enum TabTop {
    static let marker = "tab-top"
}

/// A count of taps on the tab that is already showing, per tab, so a list can scroll itself back
/// to the top when its own tab is tapped again. That is the behaviour the system bar had, and a
/// bar the app draws itself has to keep it.
@Observable
final class TabReselection {
    private var taps: [ShopTab: Int] = [:]

    func reselect(_ tab: ShopTab) {
        taps[tab, default: 0] += 1
    }

    func count(for tab: ShopTab) -> Int {
        taps[tab] ?? 0
    }
}

/// The app's own tab bar.
///
/// iOS 26 draws the system bar out of glass, and glass takes its colour from whatever scrolls
/// under it: over the store's white product photography it came out as a pale pill on a black
/// page, with a lighter block behind the selected item. It also ignores `UITabBarAppearance`, so
/// there is no way to give it the app's surface. The app owns its surfaces, so it draws the bar
/// itself: the raised surface with a hairline, the palette's colours, the same items, the same
/// badge, and the accessibility the system bar had.
struct AckTabBar: View {
    @Binding var selection: ShopTab
    let bagCount: Int
    let onReselect: (ShopTab) -> Void

    /// At accessibility text sizes the titles are dropped and the icons carry the bar. Four titles
    /// at that size cannot fit a quarter of the screen each: they wrap, collide, and spill out of
    /// the bar over the screen behind it. The icons are the same size at every setting, the bar
    /// keeps its height, and the title still reaches VoiceOver through the item's label.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 0) {
            ForEach(ShopTab.allCases, id: \.self) { tab in
                item(tab)
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tab-bar")
        .background(alignment: .top) {
            BrandTokens.ColorRole.surfaceRaised
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(BrandTokens.ColorRole.border)
                        .frame(height: 0.5)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func item(_ tab: ShopTab) -> some View {
        let isSelected = selection == tab
        return Button {
            if isSelected {
                onReselect(tab)
            } else {
                selection = tab
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 20, weight: .regular))
                    .overlay(alignment: .topTrailing) {
                        if tab == .bag, bagCount > 0 {
                            Text(bagCount > 99 ? "99+" : "\(bagCount)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(BrandTokens.Palette.onAccent)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(AckTheme.accent, in: Capsule())
                                .offset(x: 12, y: -6)
                                .accessibilityHidden(true)
                        }
                    }
                if dynamicTypeSize.isAccessibilitySize == false {
                    Text(tab.title)
                        .font(.caption2)
                }
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(isSelected ? BrandTokens.ColorRole.textPrimary : BrandTokens.ColorRole.textSecondary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tab-\(tab.title.lowercased())")
        .accessibilityLabel(tab == .bag && bagCount > 0 ? "\(tab.title), \(bagCount) items" : tab.title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityHint(isSelected ? "Already showing \(tab.title)" : "Opens \(tab.title)")
    }
}
