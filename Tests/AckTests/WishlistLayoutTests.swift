import SwiftUI
import Testing
import UIKit
@testable import Ack

@MainActor
struct WishlistLayoutTests {
    /// Measure the exact labels used by the saved-product row against uncapped reference text with
    /// the same Dynamic Type environment and width. Accessibility labels alone keep their full text
    /// even when the rendered title visibly ends in an ellipsis.
    @Test func accessibilityLabelsMakeRoomForTheFullTitleAndPrice() {
        let title = "Toughees Girls Black Leather School Shoes with Buckle and Padded Collar"
        let price = Money.zar(1_299.95)
        // A compact iPhone in portrait, minus the two grid margins.
        let width: CGFloat = 343
        let actual = measure(SavedProductLabels(title: title, price: price), width: width)
        let titleSize = measure(
            Text(title).font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true),
            width: width
        )
        let priceSize = measure(
            Text(price).font(.subheadline).fixedSize(horizontal: true, vertical: true),
            width: width
        )

        #expect(priceSize.width <= width, "The full formatted price must fit on one line")
        #expect(actual.width <= width + 1, "The labels must not overrun the row")
        #expect(abs(actual.height - (titleSize.height + 6 + priceSize.height)) <= 2,
                "The row must reserve the full height of the uncapped title and the complete price")
    }

    private func measure<V: View>(_ view: V, width: CGFloat) -> CGSize {
        let host = UIHostingController(rootView: view.environment(\.dynamicTypeSize, .accessibility5))
        return host.sizeThatFits(in: CGSize(width: width, height: 2000))
    }
}
