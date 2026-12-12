import Foundation
import Testing
@testable import Ack

/// Guards which of a block's two pictures a given width gets: the store's phone artwork below 768
/// points, the desktop artwork at or above it, and whichever one exists when a block has only one.
struct BannerArtworkTests {
    private static let desktop = URL(string: "https://cdn.shopify.com/hero.jpg")!
    private static let phone = URL(string: "https://cdn.shopify.com/hero-phone.jpg")!

    /// `<checkout>/Tests/AckTests/BannerArtworkTests.swift` -> `<checkout>`.
    private static var checkout: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    @Test func aPhoneGetsThePhoneArtwork() {
        #expect(BannerArtwork.url(desktop: Self.desktop, mobile: Self.phone, width: 393) == Self.phone)
    }

    @Test func aWideScreenGetsTheDesktopArtwork() {
        #expect(BannerArtwork.url(desktop: Self.desktop, mobile: Self.phone, width: 1024) == Self.desktop)
    }

    @Test func theBreakpointIsTheBoundaryAndNotPast() {
        #expect(BannerArtwork.url(desktop: Self.desktop, mobile: Self.phone, width: 767) == Self.phone)
        #expect(BannerArtwork.url(desktop: Self.desktop, mobile: Self.phone, width: 768) == Self.desktop)
    }

    /// Most of the feed has one picture per block. The choice must never leave a block blank.
    @Test func aBlockWithOnlyDesktopArtworkKeepsItAtEveryWidth() {
        #expect(BannerArtwork.url(desktop: Self.desktop, mobile: nil, width: 393) == Self.desktop)
        #expect(BannerArtwork.url(desktop: Self.desktop, mobile: nil, width: 1024) == Self.desktop)
    }

    @Test func aBlockWithOnlyPhoneArtworkKeepsItAtEveryWidth() {
        #expect(BannerArtwork.url(desktop: nil, mobile: Self.phone, width: 393) == Self.phone)
        #expect(BannerArtwork.url(desktop: nil, mobile: Self.phone, width: 1024) == Self.phone)
    }

    @Test func aBlockWithNoArtworkHasNoURL() {
        #expect(BannerArtwork.url(desktop: nil, mobile: nil, width: 393) == nil)
        #expect(BannerArtwork.url(desktop: nil, mobile: nil, width: 1024) == nil)
    }

    /// The first pass, before the block has been laid out, is a phone: that is what the app is.
    @Test func anUnmeasuredWidthIsTreatedAsAPhone() {
        #expect(BannerArtwork.url(desktop: Self.desktop, mobile: Self.phone, width: 0) == Self.phone)
    }

    /// The captured feed ships the pair, so the Financial Services hero can show its phone artwork
    /// on a phone instead of a sliver of the 18.6:1 desktop strip.
    @Test func theCapturedHeroCarriesBothPictures() async throws {
        let url = Self.checkout.appending(path: "Sources/Ack/Resources/home-blocks.json")
        let blocks = try await CapturedHomeContentSource.load(from: url).blocks()
        let hero = try #require(blocks.first { $0.kind == .hero }, "The capture has no hero block.")
        let desktop = try #require(hero.imageURL, "The captured hero has no desktop artwork.")
        let phone = try #require(hero.mobileImageURL, "The captured hero has no phone artwork.")
        #expect(desktop != phone)
        #expect(BannerArtwork.url(desktop: desktop, mobile: phone, width: 393) == phone)
        #expect(BannerArtwork.url(desktop: desktop, mobile: phone, width: 1024) == desktop)
    }
}
