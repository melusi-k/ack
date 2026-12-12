import SwiftUI
import UIKit

/// The tab bar's own appearance, set on the live `UITabBarController`.
///
/// `UITabBar.appearance()` is not consulted by the tab bar iOS 26 draws, and that bar is made of
/// glass, which takes its colour from whatever scrolls under it: over the store's white product
/// photography it came out as a pale pill on a black page. Setting the appearance on the
/// controller's own bar, in both the standard and the scroll-edge slot, is what takes. The
/// scroll-edge appearance is the one the floating bar uses at rest, which is the case the app
/// looks wrong in.
enum TabBarAppearance {
    /// What the app wants: an opaque bar in the same raised surface as its pages, with no shadow,
    /// and item colours from the palette so it follows the appearance like everything else.
    static var appearance: UITabBarAppearance {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = BrandTokens.UIKitRole.surfaceRaised
        appearance.shadowColor = nil

        let layouts = [
            appearance.stackedLayoutAppearance,
            appearance.inlineLayoutAppearance,
            appearance.compactInlineLayoutAppearance
        ]
        for layout in layouts {
            layout.normal.iconColor = BrandTokens.UIKitRole.textSecondary
            layout.normal.titleTextAttributes = [.foregroundColor: BrandTokens.UIKitRole.textSecondary]
            layout.selected.iconColor = BrandTokens.UIKitRole.textPrimary
            layout.selected.titleTextAttributes = [.foregroundColor: BrandTokens.UIKitRole.textPrimary]
        }
        return appearance
    }

    /// Hand a live bar the appearance, in both slots it reads from.
    @MainActor
    static func apply(to tabBar: UITabBar) {
        let appearance = appearance
        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
        tabBar.isTranslucent = false
    }
}

/// Sits inside the tab view and hands the live tab bar the app's appearance.
///
/// SwiftUI gives no handle on the `UITabBarController` it builds, so this reads it from the
/// controller hierarchy once the tab view is on screen. Debug builds are no different here: the
/// appearance is the app's, not a capture hook.
struct TabBarAppearanceReader: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController { Controller() }

    func updateUIViewController(_ controller: UIViewController, context: Context) {}

    private final class Controller: UIViewController {
        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            apply()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            apply()
        }

        private func apply() {
            guard let tabBarController else { return }
            TabBarAppearance.apply(to: tabBarController.tabBar)
        }
    }
}
