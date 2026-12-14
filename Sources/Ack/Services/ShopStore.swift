import Foundation
import Observation

/// App-wide shop state: the catalogue the user can see and the bag they are filling.
@MainActor
@Observable
final class ShopStore {
    /// What the catalogue screen should say about the load it is showing.
    enum CatalogueState: Equatable {
        case idle
        case loading
        case loaded
        /// The store has no such collection in the channel this app reads. Distinct from a
        /// collection that exists and holds nothing, which is `.loaded` with an empty grid.
        case collectionUnavailable
        case failed(String)
    }

    /// What the search screen should say about the search it is showing. `results` covers an honest
    /// empty answer as well as a full one: no match is an answer, not a failure.
    enum SearchState: Equatable {
        case idle
        case searching
        case results
        case failed(String)
    }

    static let pageSize = 12

    /// A search asks for more products than the feed does, because a size filter is checked here
    /// rather than at the store and a narrow size can leave a short page.
    static let searchPageSize = 24

    /// What a search asks for when a size filter is on, since the size is checked on what arrives.
    static let sizeFilteredPageSize = 60

    /// How many store pages a size-filtered search may ask for before it stops and says how far it
    /// got. One narrow size must not page the whole shop, and the screen has to be honest either way.
    static let sizeFilterPageBudget = 3

    private(set) var products: [Product]
    private(set) var collections: [StorefrontCollection]
    private(set) var bag: [BagLine] = []
    private(set) var catalogueState: CatalogueState = .idle

    /// True when what is on screen is the bundled sample rather than the live store.
    let isSampleCatalogue: Bool

    #if DEBUG
    /// What the bag was doing when this launch started, for the capture line: a bag that came back
    /// from this phone rather than one filled in this launch. Debug builds only.
    private(set) var bagRestoreNote: String = ""

    /// What the last bag refresh asked the shop and what came back, for the capture line. Debug
    /// builds only: a screenshot of a refreshed bag should carry the refresh, not just the bag.
    private(set) var bagRefreshSummary: String = ""

    /// What the last catalogue load asked for and what came back. Debug builds only: the capture
    /// workflow photographs it, so a screenshot of an empty grid says why it is empty.
    var lastCatalogueNote: String = ""

    /// The note as the screen shows it. The words in the search field belong in the sentence, because
    /// they are what used to empty this grid: a shot of a full shelf says nothing on its own about a
    /// search field holding "tights" unless the note says so.
    var captureCatalogueNote: String {
        var note = lastCatalogueNote
        if catalogueFilter.isClear == false {
            note += ", narrowing: \(catalogueFilter.captureDescription)"
            if let catalogueUnfilteredCount {
                note += " (the same grid unfiltered held \(catalogueUnfilteredCount))"
            }
        }
        let words = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard words.isEmpty == false else { return note }
        return "\(note), with \"\(words)\" in the search field"
    }
    #endif

    #if DEBUG
    /// How many products the shop sent for the catalogue before any filter narrowed it, so a
    /// capture's debug line can say what the filter changed. Debug builds only.
    private(set) var catalogueUnfilteredCount: Int?
    #endif

    var searchText: String = ""
    /// The department the shopper is in, from the site's own nav. Nil is the whole shop.
    private(set) var selectedDepartment: ShopDepartment?
    /// The subcategory inside the selected department, by store handle. Nil is the whole department.
    private(set) var selectedCollectionHandle: String?
    /// The curated shop the catalogue was opened from, when it was opened from one. Nil means a
    /// department, a subcategory, or the whole shop.
    private(set) var activeRule: ShopRule?

    private let client: StorefrontClient?
    private var nextCursor: String?

    /// The narrowing the shopper has put on the search, and the order they asked for.
    var filter = ProductFilter()

    /// The narrowing the catalogue screen has on. It is separate from the search filter: a shopper who
    /// narrows Kids to size M has not narrowed their search, and the other way round.
    var catalogueFilter = ProductFilter()
    private(set) var searchResults: [Product] = []
    private(set) var searchState: SearchState = .idle

    /// How many products the current search asked the store for. A size filter is checked on these,
    /// so the screen can say what the check covered.
    private(set) var searchedProductLimit: Int = 0

    /// True when a size-filtered search reached the end of the store's results, so the screen can say
    /// the size was checked across all of them rather than on the first page.
    private(set) var searchedWholeResultSet: Bool = false

    /// True when the shop answered the size itself, so the results are every product the shop has in
    /// that size rather than the ones a page of products happened to contain.
    private(set) var sizeAnsweredByStore: Bool = false

    /// The line above the search results. It counts what is on screen, in both states, and says "so
    /// far" whenever the shop has more pages the shopper has not asked for yet. A page total is never
    /// presented as the number of results.
    var searchResultsLine: String {
        let count = searchResults.count
        let products = count == 1 ? "1 product" : "\(count) products"
        let sizeClause = filter.sizes.count == 1 ? " in size \(filter.sizes.first ?? "")" : ""
        let hasMore = searchCursor != nil
        var line = "\(products)\(sizeClause)"
        if hasMore {
            line += " so far"
        }
        // A size the shop could not answer was checked on the products that came back, so the line says
        // how many products that check covered whenever the whole result set has not been read.
        if filter.sizes.isEmpty == false, sizeAnsweredByStore == false, searchedWholeResultSet == false {
            line += ". Size was checked on the first \(searchedProductLimit) products the shop returned, not the whole catalogue"
        }
        return line + "."
    }

    #if DEBUG
    /// Every pill's answer from the store, for the capture that proves the row opens products.
    private(set) var pillAuditLines: [PillAuditLine] = []

    /// What the last size-filtered search asked the store for and how it ended. Debug builds only: a
    /// capture photographs it, so a screenshot of a size search carries the proof that the search read
    /// past the first page rather than a claim that it did.
    private(set) var lastSearchScanNote: String = ""
    #endif
    private var searchCursor: String?

    /// Where the bag is kept between launches.
    private let bagStorage: BagStorage

    init(
        client: StorefrontClient? = nil,
        products: [Product] = Product.fixtureCatalogue,
        collections: [StorefrontCollection] = StorefrontCollection.builtIn,
        isSampleCatalogue: Bool = false,
        bagStorage: BagStorage = TransientBagStorage()
    ) {
        self.client = client
        self.products = products
        self.collections = collections
        self.isSampleCatalogue = isSampleCatalogue
        self.bagStorage = bagStorage
        // The bag a shopper left here last time comes back with them. Nothing is added or removed on
        // the way in: a saved line is theirs until they change it.
        let restored = bagStorage.load()
        self.bag = restored
        #if DEBUG
        if restored.isEmpty == false {
            let lines = restored.count == 1 ? "1 line" : "\(restored.count) lines"
            bagRestoreNote = "loaded \(lines) from this phone at launch, nothing added in this launch"
        }
        #endif
    }

    /// Writes the bag to this phone. Called after every change, so what is on screen is what comes
    /// back next launch.
    private func saveBag() {
        bagStorage.save(bag)
    }

    /// What the catalogue screen calls itself: the shop when one is open, the department when one is
    /// open, the whole shop otherwise.
    var screenTitle: String { activeRule?.title ?? selectedDepartment?.title ?? "Ackermans" }

    /// The collection the grid is asking the store for: the subcategory when one is chosen, otherwise
    /// the department, otherwise the whole shop.
    private var queryHandle: String? {
        if let activeRule { return activeRule.scope }
        return selectedCollectionHandle ?? selectedDepartment?.handle
    }

    /// The selected department, for code that thinks in the collections the app models.
    var selectedCollection: ProductCollection? {
        get { selectedCollectionHandle.flatMap(ProductCollection.init(rawValue:)) }
        set { selectedCollectionHandle = newValue?.rawValue }
    }

    /// Products matching the selected collection and the open shop's rule.
    ///
    /// Deliberately not the search text. The search field lives on the Search tab and writes
    /// `searchText`, which the search screen reads; filtering the catalogue by it as well meant that
    /// anything left in that field emptied every department and every shop, with no search box on
    /// screen to explain why. A catalogue screen shows what the store sent for it.
    var visibleProducts: [Product] {
        products.filter { product in
            let matchesRule = activeRule?.matches(product) ?? true
            let matchesCollection = selectedCollectionHandle.map { handle in
                product.collectionHandles.contains(handle)
            } ?? true
            return matchesRule && matchesCollection
        }
    }

    /// True when the store has another page of products to ask for.
    var canLoadMore: Bool { nextCursor != nil }

    // MARK: - Catalogue

    func loadCatalogue() async {
        #if DEBUG
        // A capture of the loading sentence: the shop holds its loading state instead of answering,
        // so the words a shopper waits on can be photographed. Debug builds only.
        if ProcessInfo.processInfo.arguments.contains("-captureShopLoading") {
            // The bundled sample would otherwise fill the grid before the store answers, and the
            // loading sentence only draws while there is nothing to show. Clearing it leaves the
            // shot as the words a shopper reads while the shop's first page is still coming.
            products = []
            catalogueState = .loading
            return
        }
        #endif
        guard let client else {
            catalogueState = .loaded
            #if DEBUG
            lastCatalogueNote = "no store connection: showing the sample catalogue"
            #endif
            return
        }

        catalogueState = .loading
        do {
            // The pill row comes from the site's own nav (ShopNavigation), so the app no longer asks
            // the store for a collection list it would only throw away.
            let page = try await client.products(
                inCollection: queryHandle,
                filter: catalogueFilter,
                first: Self.pageSize,
                after: nil
            )
            // The store applies the filter to a collection. The whole shop's products connection takes
            // no filters, so the same filter is checked here as well: it costs nothing when the store
            // has already answered it and keeps the grid honest when it has not.
            products = page.products.filter { catalogueFilter.matches($0) }
            reconcileBag(with: page.products)
            #if DEBUG
            if catalogueFilter.isClear { catalogueUnfilteredCount = page.products.count }
            #endif
            nextCursor = page.hasNextPage ? page.endCursor : nil
            catalogueState = page.collectionMissing ? .collectionUnavailable : .loaded
            #if DEBUG
            lastCatalogueNote = "asked for \(queryHandle ?? "the whole shop"), the store sent \(page.products.count) product(s)"
            #endif
        } catch {
            nextCursor = nil
            catalogueState = .failed(Self.message(for: error))
            #if DEBUG
            lastCatalogueNote = "asked for \(queryHandle ?? "the whole shop") and failed: \(Self.message(for: error))"
            #endif
        }
    }

    func loadNextPage() async {
        guard let client, let cursor = nextCursor else { return }
        do {
            let page = try await client.products(
                inCollection: queryHandle,
                filter: catalogueFilter,
                first: Self.pageSize,
                after: cursor
            )
            append(page.products.filter { catalogueFilter.matches($0) })
            nextCursor = page.hasNextPage ? page.endCursor : nil
        } catch {
            nextCursor = nil
            catalogueState = .failed(Self.message(for: error))
        }
    }

    /// Opens a department from the pill row. Any subcategory filter belongs to the department it was
    /// chosen in, so it is cleared rather than carried across.
    func selectDepartment(_ department: ShopDepartment?) async {
        guard department?.handle != selectedDepartment?.handle || activeRule != nil else { return }
        activeRule = nil
        selectedDepartment = department
        selectedCollectionHandle = nil
        // A size chosen in Kids is not a size chosen in Beauty.
        catalogueFilter.clear()
        await loadCatalogue()
    }

    /// True when the catalogue is scoped to a collection, which is the only case where the store can
    /// apply the catalogue's filter itself. The whole shop's products connection takes no filters.
    var canFilterCatalogue: Bool { queryHandle != nil }

    func selectCollection(_ handle: String?) async {
        guard handle != selectedCollectionHandle || activeRule != nil else { return }
        activeRule = nil
        selectedCollectionHandle = handle
        catalogueFilter.clear()
        await loadCatalogue()
    }

    /// Opens a curated shop: a rule over the catalogue rather than a collection the store made. Any
    /// department or subcategory belongs to the screen the shopper came from, so both are cleared
    /// rather than carried into the shop's grid.
    func openRule(_ rule: ShopRule) async {
        guard rule != activeRule else { return }
        activeRule = rule
        selectedDepartment = nil
        selectedCollectionHandle = nil
        catalogueFilter.clear()
        await loadCatalogue()
    }

    private func append(_ incoming: [Product]) {
        let known = Set(products.map(\.id))
        products.append(contentsOf: incoming.filter { known.contains($0.id) == false })
    }

    /// A sentence for the shopper, not an error code.
    static func message(for error: Error) -> String {
        guard let storefrontError = error as? StorefrontError else {
            return "Something went wrong loading the shop."
        }
        switch storefrontError {
        case .notConfigured:
            return "The shop is not connected yet."
        case .transport:
            return "The shop could not be reached. Check your connection and try again."
        case .graphQL(let detail):
            return "The shop refused the request: \(detail)"
        case .decoding:
            return "The shop sent something this app could not read."
        }
    }

    // MARK: - Search

    /// Runs the current words and filter against the store. A filter on its own is a search; an empty
    /// box with no filter is not, and asking the store for nothing would either return the whole
    /// catalogue or fail, so it is not sent.
    func search() async {
        let words = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard words.isEmpty == false || filter.isClear == false else {
            searchResults = []
            searchCursor = nil
            searchedProductLimit = 0
            searchedWholeResultSet = false
            searchState = .idle
            return
        }

        guard let client else {
            // The bundled sample is all there is, so the whole of it was checked.
            searchResults = Product.fixtureCatalogue
                .filter { filter.matches($0) }
                .filter { matchesQuery($0) }
                .ordered(by: filter.sort)
            searchCursor = nil
            searchedProductLimit = Product.fixtureCatalogue.count
            searchedWholeResultSet = true
            searchState = .results
            return
        }

        searchState = .searching
        sizeAnsweredByStore = false
        // A single size is a filter the shop can apply itself. When it can, one page is enough: there
        // is no size left to check on the products that come back, so the search stops asking for
        // pages to make up for a filter it could not send.
        let shopAnswersSize = filter.answersSizeAtStore(text: words)
        do {
            let result = try await matchingProducts(
                client: client,
                text: words,
                after: nil,
                wanted: Self.searchPageSize,
                shopAnswersSize: shopAnswersSize
            )
            searchResults = result.products
            searchCursor = result.cursor
            searchedProductLimit = result.scanned
            searchedWholeResultSet = result.reachedEnd
            sizeAnsweredByStore = shopAnswersSize
            #if DEBUG
            lastSearchScanNote = Self.scanNote(
                pages: result.pages,
                scanned: result.scanned,
                reachedEnd: result.reachedEnd,
                shopAnsweredSize: shopAnswersSize
            )
            #endif
            searchState = .results
        } catch {
            searchCursor = nil
            searchResults = []
            searchState = .failed(Self.message(for: error))
        }
    }

    #if DEBUG
    /// A live check for the capture: the same words with no size and with one size, so a screenshot can
    /// say whether every product the size search found also appears in the plain search. It reads up to
    /// `pageLimit` pages of each and stops; the counts it prints are what it actually read.
    func runSubsetCheckForCapture(words: String, size: String, pageLimit: Int = 5) async {
        guard let client else {
            lastSearchScanNote = "Live check: no store connection, nothing to compare."
            return
        }
        var plainFilter = ProductFilter()
        plainFilter.sort = filter.sort
        var sizeFilter = plainFilter
        sizeFilter.toggleSize(size)

        func read(_ filter: ProductFilter) async -> (ids: Set<String>, count: Int, pages: Int, ended: Bool)? {
            var ids = Set<String>()
            var count = 0
            var cursor: String?
            var pages = 0
            while pages < pageLimit {
                guard let page = try? await client.searchProducts(
                    text: words, filter: filter, first: 60, after: cursor
                ) else { return nil }
                count += page.products.count
                ids.formUnion(page.products.map(\.id))
                cursor = page.hasNextPage ? page.endCursor : nil
                pages += 1
                if cursor == nil { return (ids, count, pages, true) }
            }
            return (ids, count, pages, false)
        }

        guard let plain = await read(plainFilter), let sized = await read(sizeFilter) else {
            lastSearchScanNote = "Live check: the shop did not answer one of the two searches."
            return
        }
        let missing = sized.ids.subtracting(plain.ids)
        let plainEnd = plain.ended ? "" : " (stopped at \(pageLimit) pages)"
        let sizeEnd = sized.ended ? "" : " (stopped at \(pageLimit) pages)"
        let verdict = missing.isEmpty
            ? "all \(sized.count) of the size products appear in the plain search"
            : "\(missing.count) of \(sized.count) size products do not appear in the plain search"
        lastSearchScanNote = "Live check: \"\(words)\" plain \(plain.count) products\(plainEnd); size \(size) \(sized.count) products\(sizeEnd); \(verdict)."
    }

    /// The line a capture shows under the results: what the search asked the store for.
    static func scanNote(pages: Int, scanned: Int, reachedEnd: Bool, shopAnsweredSize: Bool) -> String {
        let asked = pages == 1 ? "1 page" : "\(pages) pages"
        if shopAnsweredSize {
            return "Debug: the shop filtered by size, asked it for \(asked), read \(scanned) products."
        }
        let end = reachedEnd ? "the store had no more" : "the page budget ran out"
        return "Debug: asked the store for \(asked), read \(scanned) products, \(end)."
    }
    #endif

    /// Asks the store for pages until `wanted` products survive the filter, the store runs out of
    /// results, or the page budget is spent.
    ///
    /// The store answers the words, the collection, the price and the availability itself. Size is
    /// not a search term: the Storefront product query cannot ask for "a variant of this size that is
    /// in stock", so a size is matched here. One page of results is not enough to answer that
    /// question, which is why a size-filtered search reads on until it has an answer or runs out.
    private func matchingProducts(
        client: any StorefrontClient,
        text: String,
        after cursor: String?,
        wanted: Int,
        shopAnswersSize: Bool = false
    ) async throws -> (products: [Product], cursor: String?, reachedEnd: Bool, scanned: Int, pages: Int) {
        var matches: [Product] = []
        var cursor = cursor
        var scanned = 0
        var reachedEnd = false
        var pages = 0
        // The shop answers the words unless the search is inside a collection, which takes no query.
        // When the words are matched here, one page is not enough to answer them: the matching product
        // may be further in, so the search reads on within the same budget the size filter uses.
        let shopAnswersWords = filter.answersWordsAtStore(text: text)
        let budget: Int
        if filter.sizes.isEmpty || shopAnswersSize {
            budget = shopAnswersWords ? 1 : Self.sizeFilterPageBudget
        } else {
            budget = Self.sizeFilterPageBudget
        }

        while pages < budget {
            let page = try await client.searchProducts(
                text: text,
                filter: filter,
                first: firstPageSize,
                after: cursor
            )
            scanned += page.products.count
            matches.append(contentsOf: page.products.filter { product in
                guard filter.matches(product) else { return false }
                return shopAnswersWords || matchesQuery(product)
            })
            cursor = page.hasNextPage ? page.endCursor : nil
            pages += 1
            if cursor == nil {
                reachedEnd = true
                break
            }
            if matches.count >= wanted {
                break
            }
        }
        return (matches, cursor, reachedEnd, scanned, pages)
    }

    /// How many products to ask for first: more when a size filter will be checked here.
    private var firstPageSize: Int {
        filter.sizes.isEmpty ? Self.searchPageSize : Self.sizeFilteredPageSize
    }

    /// The next page of the same search, appended without duplicates.
    func loadMoreSearchResults() async {
        guard let client, let cursor = searchCursor else { return }
        do {
            let result = try await matchingProducts(
                client: client,
                text: searchText.trimmingCharacters(in: .whitespacesAndNewlines),
                after: cursor,
                wanted: Self.searchPageSize
            )
            let known = Set(searchResults.map(\.id))
            searchResults.append(contentsOf: result.products.filter { known.contains($0.id) == false })
            searchCursor = result.cursor
            searchedProductLimit += result.scanned
            searchedWholeResultSet = result.reachedEnd
            #if DEBUG
            lastSearchScanNote = Self.scanNote(
                pages: result.pages,
                scanned: searchedProductLimit,
                reachedEnd: result.reachedEnd,
                shopAnsweredSize: sizeAnsweredByStore
            )
            #endif
        } catch {
            searchCursor = nil
            searchState = .failed(Self.message(for: error))
        }
    }

    /// True when the store has another page of this search to ask for.
    var canLoadMoreSearchResults: Bool { searchCursor != nil }

    /// Clears every filter in one action and runs the search again, so the results on screen match
    /// what the filter control says.
    func clearFilters() async {
        filter.clear()
        await search()
    }

    /// Picks a collection for the search and runs it, the way the shop's pills reload the catalogue.
    func selectSearchCollection(_ handle: String?) async {
        guard filter.collectionHandle != handle else { return }
        filter.collectionHandle = handle
        await search()
    }

    private func matchesQuery(_ product: Product) -> Bool {
        let words = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return words.isEmpty || product.title.localizedCaseInsensitiveContains(words)
    }

    // MARK: - Bag

    /// What the bag last had to say about a quantity it would not take.
    enum BagNotice: Equatable {
        case quantityCapped(title: String, size: String, limit: Int)

        var message: String {
            switch self {
            case let .quantityCapped(title, size, limit):
                if limit <= 0 {
                    return "\(title), size \(size), is out of stock and was not added."
                }
                let left = limit == 1 ? "1 left" : "\(limit) left"
                return "Only \(left) of \(title), size \(size). The bag holds \(limit)."
            }
        }
    }

    /// The boundary where the store's own checkout begins. Built from the bag, so a bag that
    /// cannot be addressed as a cart permalink reports that instead of opening a broken sheet.
    var handoff: CheckoutHandoff { CheckoutHandoff(url: CartPermalink.url(for: bag)) }

    /// Checkouts that have already been completed. The SDK does not deduplicate completion, so the
    /// bag is cleared once per checkout and a repeated completion does nothing.
    private var completedCheckouts: Set<String> = []

    private(set) var bagNotice: BagNotice?

    var bagCount: Int {
        bag.reduce(0) { $0 + $1.quantity }
    }

    /// What the shopper would actually pay: the lines that can still be bought. A line the shop no
    /// longer has, or whose size has sold out, keeps its price on its row but is not counted here,
    /// because a total that includes it is a number nobody can pay. The bag says so under the total.
    var bagTotal: Decimal {
        buyableLines.reduce(Decimal.zero) { $0 + $1.lineTotal }
    }

    /// The lines the total counts: everything that can be bought right now.
    var buyableLines: [BagLine] {
        bag.filter { $0.isOutOfStock == false && isMissingFromShop($0) == false }
    }

    /// What the total leaves out, so the bag can say the amount rather than only the reason.
    var bagTotalNotCounted: Decimal {
        unavailableLines.reduce(Decimal.zero) { $0 + $1.lineTotal }
    }

    var isBagEmpty: Bool { bag.isEmpty }

    /// Lines whose variant cannot be bought any more.
    var outOfStockLines: [BagLine] { bag.filter(\.isOutOfStock) }

    /// Products the last bag refresh found no product for. Not saved with the bag: whether a product
    /// is still in the shop is a fact about the shop now, and the next refresh works it out again.
    private(set) var missingBagProductIDs: Set<String> = []

    /// What the last bag refresh had to say, when it could not reach the shop. The bag says it above
    /// the total rather than showing prices as if they were today's.
    private(set) var bagRefreshNote: String?

    /// True when the shop no longer has this line's product at all.
    func isMissingFromShop(_ line: BagLine) -> Bool {
        missingBagProductIDs.contains(line.product.id)
    }

    /// Lines that cannot be handed to a checkout: the size is gone, or the shop no longer has the
    /// product at all.
    var unavailableLines: [BagLine] {
        bag.filter { $0.isOutOfStock || isMissingFromShop($0) }
    }

    /// Asks the shop what the bag's lines are worth now, in one call for the whole bag. This is what
    /// stops a line left overnight from showing yesterday's price until the shopper happens to open
    /// the product again.
    ///
    /// A line whose product the shop no longer has stays in the bag, marked, rather than vanishing:
    /// what a shopper put there is theirs to remove, and something disappearing on its own is a worse
    /// surprise than something that says it is gone.
    func refreshBag() async {

        #if DEBUG
        // A layout test seeds its own bag and must not have the shop rewrite it while it runs.
        if ProcessInfo.processInfo.arguments.contains("-uiTestBag") { return }
        #endif
        guard let client, bag.isEmpty == false else { return }
        let ids = Array(Set(bag.map(\.product.id)))
        do {
            let fresh = try await client.products(ids: ids)
            let found = Dictionary(fresh.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            missingBagProductIDs = Set(ids).subtracting(found.keys)
            bagRefreshNote = nil
            var changed = false
            for index in bag.indices {
                let line = bag[index]
                guard let product = found[line.product.id] else { continue }
                let limit = stockLimit(of: product, size: line.size)
                let variant = variantID(of: product, size: line.size)
                guard line.product != product || line.stockLimit != limit || line.variantID != variant else {
                    continue
                }
                bag[index] = BagLine(
                    product: product,
                    size: line.size,
                    quantity: line.quantity,
                    stockLimit: limit,
                    variantID: variant
                )
                changed = true
            }
            if changed { saveBag() }
            #if DEBUG
            let lineWord = ids.count == 1 ? "1 line" : "\(ids.count) lines"
            let gone = missingBagProductIDs.count
            let answer = gone == 0
                ? "all still in the shop"
                : (gone == 1 ? "1 no longer in the shop" : "\(gone) no longer in the shop")
            bagRefreshSummary = "asked the shop about \(lineWord) at launch: \(answer)"
            #endif
        } catch is CancellationError {
            return
        } catch {
            // The shop did not answer. The bag keeps the prices it already shows and says where they
            // came from, rather than putting an error where the bag should be.
            bagRefreshNote = "The shop could not be reached, so these are the prices from when they were added."
        }
    }

    /// The shop's own answer for one product, for a page that was opened from a list the shop may
    /// have moved on from since. Nil when the shop cannot be reached or no longer has the product,
    /// so the page keeps what it already shows rather than blanking: a page with yesterday's price
    /// is better than an empty page, and the page says when it could not check.
    func freshProduct(id: String) async -> Product? {
        guard let client else { return nil }
        do {
            let fresh = try await client.products(ids: [id])
            return fresh.first { $0.id == id }
        } catch {
            return nil
        }
    }

    /// A handoff needs something in the bag, no dead lines, and a connected handoff - which this
    /// build does not have, so this stays false for the right reason.
    var canStartCheckout: Bool {
        isBagEmpty == false && unavailableLines.isEmpty && handoff.isConnected
    }

    func replaceCatalogue(_ products: [Product]) {
        self.products = products
        reconcileBag(with: products)
    }

    /// Brings saved bag lines up to what the store says now for the products a page just returned:
    /// price, sizes, stock and the variant id the checkout needs. The quantity and the size are the
    /// shopper's and are left alone. A line for a product this page did not carry is left as it was
    /// until a page that does carry it comes along, rather than being dropped on a guess.
    private func reconcileBag(with loaded: [Product]) {
        guard bag.isEmpty == false else { return }
        var changed = false
        for index in bag.indices {
            let line = bag[index]
            guard let fresh = loaded.first(where: { $0.id == line.product.id }) else { continue }
            let limit = stockLimit(of: fresh, size: line.size)
            let variant = variantID(of: fresh, size: line.size)
            guard line.product != fresh || line.stockLimit != limit || line.variantID != variant else {
                continue
            }
            bag[index] = BagLine(
                product: fresh,
                size: line.size,
                quantity: line.quantity,
                stockLimit: limit,
                variantID: variant
            )
            changed = true
        }
        if changed { saveBag() }
    }

    func add(_ product: Product, size: String) {
        let limit = stockLimit(of: product, size: size)
        if let index = bag.firstIndex(where: { $0.product.id == product.id && $0.size == size }) {
            let next = bag[index].quantity + 1
            if let limit, next > limit {
                bag[index].stockLimit = limit
                bagNotice = .quantityCapped(title: product.title, size: size, limit: limit)
                saveBag()
                return
            }
            bag[index].quantity = next
            if let limit { bag[index].stockLimit = limit }
            bagNotice = nil
        } else {
            if let limit, limit <= 0 {
                bagNotice = .quantityCapped(title: product.title, size: size, limit: 0)
                return
            }
            bag.append(
                BagLine(
                    product: product,
                    size: size,
                    quantity: 1,
                    stockLimit: limit,
                    variantID: variantID(of: product, size: size)
                )
            )
            bagNotice = nil
        }
        #if DEBUG
        // Something was added in this launch, so the capture line about a restored bag is no longer
        // the whole truth about what is on screen.
        bagRestoreNote = ""
        #endif
        saveBag()
    }

    /// Puts a line back in the bag exactly as it was, for undoing a move to the wishlist. Unlike
    /// `add`, it does not bump a quantity or cap against stock: it is the line the shopper had.
    func restore(_ line: BagLine) {
        if let index = bag.firstIndex(where: { $0.product.id == line.product.id && $0.size == line.size }) {
            bag[index].quantity += line.quantity
        } else {
            bag.append(line)
        }
        bagNotice = nil
        saveBag()
    }

    func setQuantity(_ quantity: Int, for lineID: BagLine.ID) {
        guard let index = bag.firstIndex(where: { $0.id == lineID }) else { return }
        if quantity <= 0 {
            bag.remove(at: index)
            bagNotice = nil
            saveBag()
            return
        }
        let line = bag[index]
        if let limit = line.quantityLimit, quantity > limit {
            bag[index].quantity = limit
            bagNotice = .quantityCapped(title: line.product.title, size: line.size, limit: limit)
            saveBag()
            return
        }
        bag[index].quantity = quantity
        bagNotice = nil
        saveBag()
    }

    func remove(lineIDs: Set<BagLine.ID>) {
        bag.removeAll { lineIDs.contains($0.id) }
        bagNotice = nil
        saveBag()
    }

    func quantity(of product: Product, size: String) -> Int {
        bag.first { $0.product.id == product.id && $0.size == size }?.quantity ?? 0
    }

    func clearBagNotice() {
        bagNotice = nil
    }

    /// Records a completed checkout and empties the bag. Idempotent: the second call for the same
    /// checkout returns false and changes nothing, because the SDK can report completion twice.
    @discardableResult
    func completeCheckout(id: String) -> Bool {
        guard completedCheckouts.contains(id) == false else { return false }
        completedCheckouts.insert(id)
        bag.removeAll()
        bagNotice = nil
        saveBag()
        return true
    }

    /// The Storefront id of the variant a size belongs to, when the store sent one.
    private func variantID(of product: Product, size: String) -> String? {
        if let variant = product.variants.first(where: { $0.size == size }) {
            return variant.id
        }
        if size == "One size", product.variants.count == 1 {
            return product.variants[0].id
        }
        return nil
    }

    #if DEBUG
    /// A hook for capturing the bag on CI: puts a line in the bag as given, even when the variant
    /// cannot be bought, so a screenshot can show a dead line. Debug builds only.
    func seedBagLineForCapture(product: Product, size: String, quantity: Int) {
        bag.append(
            BagLine(
                product: product,
                size: size,
                quantity: quantity,
                stockLimit: product.variants.first { $0.size == size }?.quantityAvailable
            )
        )
        bagRestoreNote = ""
        saveBag()
    }

    /// A hook for the bag's UI test: empties the bag so a test on a reused simulator starts from a
    /// known bag, not one an earlier launch left behind. Debug builds only.
    func emptyBagForCapture() {
        bag.removeAll()
        missingBagProductIDs = []
        bagRestoreNote = ""
        saveBag()
    }

    /// A hook for the bag's UI test: marks a line's product as one the shop no longer has, without
    /// asking the shop, so a layout test does not depend on the store answering. Debug builds only.
    func markMissingForCapture(_ productID: String) {
        missingBagProductIDs.insert(productID)
    }
    #endif

    /// How many the store said it had of this variant, when it said anything at all.
    private func stockLimit(of product: Product, size: String) -> Int? {
        if let variant = product.variants.first(where: { $0.size == size }) {
            return variant.quantityAvailable
        }
        if size == "One size", product.variants.count == 1 {
            return product.variants[0].quantityAvailable
        }
        return nil
    }
}

#if DEBUG
/// One line of the pill audit: the site's wording, the handle the grid asks the store for, and
/// what the store answered for that handle.
struct PillAuditLine: Identifiable, Hashable, Sendable {
    let title: String
    let handle: String
    let answer: String

    var id: String { handle }
}

extension ShopStore {
    /// Every handle the pill row and its subcategory row ask the store for, in the order they
    /// appear on screen. One list, so the audit cannot quietly cover less than the row does.
    static var pillAuditHandles: [(title: String, handle: String)] {
        ShopNavigation.departments.flatMap { department in
            [(department.title, department.handle)]
                + department.subcategories.map { ($0.title, $0.handle) }
        }
    }

    /// The line one handle gets, from what the store answered.
    static func pillAuditAnswer(for page: ProductPage?, error: String? = nil) -> String {
        if let error { return "failed: \(error)" }
        guard let page else { return "not asked" }
        if page.collectionMissing { return "not in this channel" }
        if page.products.isEmpty { return "0 products" }
        return page.hasNextPage ? "\(page.products.count)+ products" : "\(page.products.count) products"
    }

    /// Asks the store about every pill, one at a time, and keeps every answer, so one screen can
    /// answer for all of them. Anything that failed or came back empty is asked a second time:
    /// a slow answer is not an empty shelf, and the second answer says it was the second.
    func runPillAuditForCapture() async {
        guard let client else {
            pillAuditLines = Self.pillAuditHandles.map {
                PillAuditLine(title: $0.title, handle: $0.handle, answer: "no store connection")
            }
            return
        }
        var lines: [PillAuditLine] = []
        for entry in Self.pillAuditHandles {
            lines.append(
                PillAuditLine(
                    title: entry.title,
                    handle: entry.handle,
                    answer: await Self.askStoreForPillAudit(client, handle: entry.handle)
                )
            )
        }
        for index in lines.indices {
            let first = lines[index].answer
            let worthAskingAgain = first == "0 products"
                || first == "not in this channel"
                || first.hasPrefix("failed")
            guard worthAskingAgain else { continue }
            let again = await Self.askStoreForPillAudit(client, handle: lines[index].handle)
            if again != first {
                lines[index] = PillAuditLine(
                    title: lines[index].title,
                    handle: lines[index].handle,
                    answer: "\(again) (second pass)"
                )
            }
        }
        pillAuditLines = lines
    }

    /// One handle, asked through the same store call the Shop grid uses.
    private static func askStoreForPillAudit(_ client: StorefrontClient, handle: String) async -> String {
        do {
            let page = try await client.products(
                inCollection: handle,
                filter: ProductFilter(),
                first: 1,
                after: nil
            )
            return pillAuditAnswer(for: page)
        } catch {
            return "failed: \(Self.message(for: error))"
        }
    }
}
#endif
