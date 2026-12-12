import SwiftUI
import UIKit

/// What shape a piece of banner artwork is, judged from its own pixels.
///
/// The store's banners are not one shape. A hero can be a wide desktop strip (1600 by 86) and a
/// promo can be a portrait poster (576 by 768). A fixed frame cannot hold both without either
/// cropping the picture or letterboxing it in a colour that is not the picture's, so a banner block
/// asks the artwork what shape it is and draws it that way.
enum BannerShape: Equatable {
    /// Artwork with a shape worth drawing at phone width. It is drawn to fit, in its own shape.
    case banner

    /// A desktop strip: so wide that at phone width its words would be a few points tall. The
    /// block shows its heading and its link instead of a sliver of artwork.
    case strip

    /// The artwork has not loaded, has no URL, or has no size.
    case unknown

    /// Wider than this, artwork is a strip rather than a banner. A 6:1 artwork at 393 points wide
    /// is about 65 points tall and still reads; an 18:1 one is 21 points and does not.
    static let stripThreshold: CGFloat = 6

    static func of(width: CGFloat, height: CGFloat) -> BannerShape {
        guard width > 0, height > 0 else { return .unknown }
        return width / height > stripThreshold ? .strip : .banner
    }
}

/// Which of a block's two artwork URLs belongs at a given width.
///
/// A banner whose desktop artwork is a wide strip usually ships a second picture for phones: the
/// Financial Services hero is 1600 by 86 on desktop and 768 by 138 on a phone, and the store picks
/// between them with responsive visibility classes. The app prefers the phone artwork below 768
/// points, the width at which a landscape phone or an iPad stops being phone-shaped, and the
/// desktop artwork at or above it. Whichever the block has, it shows something: a block with only
/// one picture keeps that picture at every width.
enum BannerArtwork {
    /// Below this width a block gets the phone artwork, when it has one.
    static let mobileBreakpoint: CGFloat = 768

    static func url(desktop: URL?, mobile: URL?, width: CGFloat) -> URL? {
        width >= mobileBreakpoint ? (desktop ?? mobile) : (mobile ?? desktop)
    }
}

/// Banner artwork, loaded once and drawn in its own shape.
///
/// Product photography is cropped to fill a tile, because a tile has a shape of its own. Banner
/// artwork is the opposite: the picture *is* the design, so it is drawn to fit and the block takes
/// the height the artwork needs. Nothing is stretched and nothing is letterboxed.
struct BannerImage: View {
    let url: URL?

    /// Called with the shape once it is known, so the block can decide what else to show.
    var onShapeChange: (BannerShape) -> Void = { _ in }

    @State private var image: UIImage?
    @State private var shape: BannerShape = .unknown

    var body: some View {
        Group {
            if let image, shape == .banner {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: BrandTokens.Radius.large))
            } else {
                // A real, empty view rather than nothing at all: a Group with no content has no view
                // to hang the load task on, so the artwork would never be fetched.
                Color.clear.frame(height: 0)
            }
        }
        .task(id: url) { await load() }
    }

    private func load() async {
        guard let url else {
            report(.unknown)
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let loaded = UIImage(data: data) else {
                report(.unknown)
                return
            }
            image = loaded
            report(BannerShape.of(width: loaded.size.width, height: loaded.size.height))
        } catch {
            report(.unknown)
        }
    }

    private func report(_ shape: BannerShape) {
        self.shape = shape
        onShapeChange(shape)
    }
}
