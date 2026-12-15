import SwiftUI

/// The home screen, in the reference app's shape: the pill row, the department grid, the A-List
/// hero, and product rows.
///
/// The view does not know whether the rows were captured from the site or read from the shop's
/// `home_block` metaobject. It draws what the source returns, and says plainly when the source
/// fails instead of showing an empty screen that looks like a shop with nothing in it.
///
/// The feed's banner blocks are not drawn here any more. The reference's home is the grid, the hero
/// and product rows; a banner pushing those down the screen is not what the target shows.
struct HomeFeedView: View {
    let source: any HomeContentSource
    let client: any StorefrontClient

    /// Called when the shopper taps the search field in the header.
    var openSearch: () -> Void = {}

    /// A notice in the feed, the way the reference app carries its delivery card. It is the first
    /// item in the feed rather than a card floating over it: drawn over the feed it covered the pill
    /// row, and at a large text size it covered the pills completely.
    var notice: HomeNotice? = nil

    @State private var phase: Phase = .loading

    /// Taps on the Shop tab while it is already showing.
    @Environment(TabReselection.self) private var reselection

    private enum Phase {
        case loading
        case loaded([HomeBlock])
        case failed
    }

    var body: some View {
        VStack(spacing: 0) {
            HomeHeaderView(openSearch: openSearch)
            content
        }
        .background(BrandTokens.ColorRole.surface)
        .task { await load() }
    }

    @ViewBuilder
    private var content: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 24) {
                    // The notice is the first thing in the feed rather than something floating over
                    // it. A card drawn over the feed covered the pill row, and at a large text size
                    // it covered the pills completely.
                    if let notice {
                        HomeNoticeCard(notice: notice)
                            .padding(.horizontal)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .id(HomeSection.notice)
                    }
                    HomePillRow()
                        .id(HomeSection.pills)
                    DepartmentGrid(client: client)
                        .id(HomeSection.departments)
                    AListHeroPanel()
                        .id(HomeSection.hero)
                    HomeProductRow(heading: "A-List Styles", collectionHandle: "a-list", client: client)
                        .id(HomeSection.aList)

                    // The reference's For You rows. Each one names the store collection it draws
                    // from, because only the wishlist row knows anything about this shopper.
                    ForYouSection(client: client)
                        .id(HomeSection.forYou)

                    if case .failed = phase {
                        ContentUnavailableView(
                            "The home screen could not be loaded",
                            systemImage: "exclamationmark.triangle",
                            description: Text("Pull down to try again.")
                        )
                        .padding(.horizontal)
                    } else {
                        ForEach(productRows) { block in
                            HomeProductRow(
                                heading: block.heading,
                                collectionHandle: block.collectionHandle,
                                client: client
                            )
                            .id(HomeSection.rows)
                        }
                    }
                }
                .padding(.vertical, 16)
            }
            .refreshable { await load() }
            .task { scrollForCapture(proxy) }
            .onChange(of: reselection.count(for: .shop)) { _, _ in
                withAnimation { proxy.scrollTo(HomeSection.pills, anchor: .top) }
            }
        }
    }

    /// The store's own product rows, in the store's order, from whatever the source returned. A
    /// banner block is not a row and is left out.
    private var productRows: [HomeBlock] {
        guard case .loaded(let blocks) = phase else { return [] }
        return blocks.filter { $0.kind == .carousel && $0.collectionHandle != nil }
    }

    private func load() async {
        do {
            phase = .loaded(try await source.blocks())
        } catch {
            phase = .failed
        }
    }

    /// A hook for capturing a section on CI: launched with `-captureHomeSection <section>`, the feed
    /// scrolls to that section once it has drawn, so a row below the fold can be photographed.
    /// Debug builds only, and with the argument absent nothing moves.
    private func scrollForCapture(_ proxy: ScrollViewProxy) {
        #if DEBUG
        guard let section = ProcessInfo.processInfo.captureHomeSection else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            withAnimation { proxy.scrollTo(section, anchor: .top) }
        }
        #endif
    }
}

/// The home screen's sections, named so a capture launch can scroll to one.
enum HomeSection: String, Hashable {
    case notice
    case pills
    case departments
    case hero
    case aList
    case forYou
    case rows
}

#if DEBUG
extension ProcessInfo {
    /// The section named by `-captureHomeSection <section>` on the command line, if any.
    var captureHomeSection: HomeSection? {
        guard
            let index = arguments.firstIndex(of: "-captureHomeSection"),
            arguments.index(after: index) < arguments.endIndex
        else {
            return nil
        }
        return HomeSection(rawValue: arguments[arguments.index(after: index)])
    }
}
#endif
