import Foundation

/// Where the home screen's blocks come from.
///
/// The screens render what this returns and do not know which source answered: the capture
/// shipped in the app, or the shop's `home_block` metaobject. `docs/PROPOSAL-home-blocks.md`
/// records why both exist.
protocol HomeContentSource: Sendable {
    func blocks() async throws -> [HomeBlock]
}

enum HomeContentError: Error, Equatable {
    /// The captured feed is not in the app bundle.
    case capturedContentMissing
    /// The captured feed is there but cannot be read.
    case capturedContentUnreadable
    /// The store answered with something the app cannot read.
    case storeUnreadable
}

/// A source with nothing to say, used when the capture that ships cannot be read.
///
/// It fails rather than answering with an empty list, so the home screen shows its failure state
/// instead of looking like a shop with nothing in it.
struct MissingHomeContentSource: HomeContentSource {
    func blocks() async throws -> [HomeBlock] {
        throw HomeContentError.capturedContentMissing
    }
}
