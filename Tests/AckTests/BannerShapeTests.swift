import Foundation
import Testing
@testable import Ack

struct BannerShapeTests {
    @Test func aPortraitPosterIsDrawnInItsOwnShape() {
        // The store's promo banner: 576 by 768.
        #expect(BannerShape.of(width: 576, height: 768) == .banner)
    }

    @Test func aSquareBannerIsDrawnInItsOwnShape() {
        #expect(BannerShape.of(width: 1080, height: 1080) == .banner)
    }

    @Test func anOrdinaryWideBannerIsDrawnInItsOwnShape() {
        // 3:1, which at phone width is about 130 points tall.
        #expect(BannerShape.of(width: 1200, height: 400) == .banner)
    }

    @Test func aDesktopStripIsNotDrawn() {
        // The store's Financial Services hero: 1600 by 86, an 18.6:1 strip.
        #expect(BannerShape.of(width: 1600, height: 86) == .strip)
    }

    @Test func theStripThresholdIsTheBoundaryAndNotPast() {
        #expect(BannerShape.of(width: 600, height: 100) == .banner)
        #expect(BannerShape.of(width: 601, height: 100) == .strip)
    }

    @Test func artworkWithNoSizeIsUnknown() {
        #expect(BannerShape.of(width: 0, height: 0) == .unknown)
        #expect(BannerShape.of(width: 100, height: 0) == .unknown)
    }
}
