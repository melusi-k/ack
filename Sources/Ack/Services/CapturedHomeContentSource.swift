import Foundation

/// The home screen as captured from www.ackermans.co.za and shipped with the app.
///
/// The capture is a snapshot. Every block records the URL it came from, so re-capturing is a
/// re-read rather than an archaeology exercise, and the proposal explains why the app cannot
/// read these blocks from the store in the first place.
struct CapturedHomeContentSource: HomeContentSource {
    struct Feed: Codable, Sendable, Equatable {
        let capturedFrom: URL
        let capturedAt: String
        let blocks: [HomeBlock]
    }

    let feed: Feed

    init(feed: Feed) {
        self.feed = feed
    }

    func blocks() async throws -> [HomeBlock] {
        feed.blocks.sorted { $0.position < $1.position }
    }

    /// The capture that ships in the app.
    static func bundled(in bundle: Bundle = .main) throws -> CapturedHomeContentSource {
        guard let url = bundle.url(forResource: "home-blocks", withExtension: "json") else {
            throw HomeContentError.capturedContentMissing
        }
        return try load(from: url)
    }

    static func load(from url: URL) throws -> CapturedHomeContentSource {
        do {
            let data = try Data(contentsOf: url)
            return CapturedHomeContentSource(feed: try JSONDecoder().decode(Feed.self, from: data))
        } catch {
            throw HomeContentError.capturedContentUnreadable
        }
    }
}
