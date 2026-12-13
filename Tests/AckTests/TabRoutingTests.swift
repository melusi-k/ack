import Foundation
import Testing
@testable import Ack

/// The product page offers the bag through the app's own tab selection. This covers the door: what
/// it does when the app has said how to move, and that it does nothing quietly when it has not, so a
/// page drawn on its own cannot crash or steal the tab.
@MainActor
struct TabRoutingTests {
    @Test func movesToTheTabTheAppConnected() {
        let routing = TabRouting()
        var asked: [ShopTab] = []
        routing.connect { asked.append($0) }

        routing.show(.bag)

        #expect(asked == [.bag])
    }

    /// A page can be drawn before the app connects. Asking for a tab then is harmless, and is not
    /// replayed later: moving the shopper after the fact would be a surprise of its own.
    @Test func doesNotReplayATabAskedForBeforeTheAppConnected() {
        let routing = TabRouting()
        routing.show(.bag)

        var asked: [ShopTab] = []
        routing.connect { asked.append($0) }

        #expect(asked.isEmpty)
    }
}
