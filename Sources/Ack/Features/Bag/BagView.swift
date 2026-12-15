import SwiftUI
import ShopifyCheckoutKit

struct BagView: View {
    @Environment(ShopStore.self) private var shop
    @Environment(WishlistStore.self) private var wishlist
    /// Taps on the Bag tab while it is already showing.
    @Environment(TabReselection.self) private var reselection

    @State private var isPresentingCheckout = false
    /// The line the shopper just moved to the wishlist, so the confirmation can offer the way back.
    @State private var movedLine: BagLine?
    /// True when that product was already on the wishlist, so undoing does not take it off again.
    @State private var movedWasAlreadySaved = false
    /// What to say when the wishlist would not take the line, so the shopper knows why it stayed.
    @State private var moveFailure: String?
    /// The line the shopper just took out of the bag, so the removal can be undone.
    @State private var removedLine: BagLine?
    /// Measured height of the checkout bar, so the list can end above it.
    @State private var checkoutBarHeight: CGFloat = 0

    /// At an accessibility text size the pinned bar cannot carry four sentences and the button at
    /// once: it took the whole screen and cut its own copy to "...". The bar keeps the total and the
    /// button, and the sentences move into the list.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var checkoutFailure: String?
    /// Set once the store's checkout reports completion, and only when the bag clear actually
    /// happened, so a repeated completion cannot show the confirmation twice.
    @State private var didCompleteCheckout = false

    /// The bag's own stack. A line opens its product from here, so the bag is a way back into
    /// browsing rather than a dead end: the shopper can look at the photos, change size or check
    /// stock without hunting for the product again in the catalogue.
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if didCompleteCheckout {
                    confirmation
                } else if shop.isBagEmpty {
                    ContentUnavailableView(
                        "Your bag is empty",
                        systemImage: "bag",
                        description: Text("Add something from the shop and it will show up here.")
                    )
                } else {
                    ScrollViewReader { proxy in
                    List {
                        Section {
                            ForEach(shop.bag) { line in
                                BagLineRow(
                                    line: line,
                                    onSaveForLater: { moveToWishlist(line) },
                                    onRemove: { removeLine(line) }
                                )
                                    .id(line.id)
                            }
                            .onDelete(perform: delete)
                        } header: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lineCountLabel)
                                    .id(TabTop.marker)
                                if let movedLine {
                                    HStack(spacing: 8) {
                                        Text("Saved to your wishlist.")
                                        Button("Undo") { undoMove(movedLine) }
                                            .accessibilityIdentifier("bag-undo-save-for-later")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(nil)
                                    .accessibilityIdentifier("bag-moved-to-wishlist")
                                }
                                if let removedLine {
                                    // A visible Remove is easier to hit by accident than the swipe it
                                    // replaced, so taking a line out of the bag says so and offers the
                                    // way back in the same breath, like Save for later does.
                                    HStack(spacing: 8) {
                                        Text("Removed from your bag.")
                                        Button("Undo") { undoRemove(removedLine) }
                                            .accessibilityIdentifier("bag-undo-remove")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(nil)
                                    .accessibilityIdentifier("bag-line-removed")
                                }
                                if let moveFailure {
                                    Text(moveFailure)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .textCase(nil)
                                        .accessibilityIdentifier("bag-move-failed")
                                }
                                #if DEBUG
                                // The capture workflow photographs these lines. They sit above the
                                // lines, not in the footer, so a long bag cannot push them off screen.
                                if CaptureNotes.isOn, shop.bagRestoreNote.isEmpty == false {
                                    Text("Capture note: \(shop.bagRestoreNote)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .textCase(nil)
                                        .accessibilityIdentifier("bag-restore-note")
                                }
                                if CaptureNotes.isOn, shop.bagRefreshSummary.isEmpty == false {
                                    Text("Capture note: \(shop.bagRefreshSummary)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .textCase(nil)
                                        .accessibilityIdentifier("bag-refresh-note")
                                }
                                #endif
                            }
                        } footer: {
                            if let notice = shop.bagNotice {
                                Text(notice.message)
                                    .foregroundStyle(.secondary)
                            }
                            if dynamicTypeSize.isAccessibilitySize {
                                checkoutExplanations
                            }
                        }
                    }
                    // The bar floats over the list, and the list's scroll content is inset by
                    // exactly the bar's measured height, so the last line can always be scrolled
                    // clear of it instead of resting underneath.
                    .contentMargins(.bottom, BagLayout.bottomContentInset(barHeight: checkoutBarHeight), for: .scrollContent)
                    .overlay(alignment: .bottom) {
                        checkoutBar
                            .onGeometryChange(for: CGFloat.self) { proxy in
                                proxy.size.height
                            } action: { height in
                                checkoutBarHeight = height
                            }
                    }
                    .onChange(of: reselection.count(for: .bag)) { _, _ in
                        withAnimation { proxy.scrollTo(TabTop.marker, anchor: .top) }
                    }
                    #if DEBUG
                    // A hook for capturing the end of a long bag on CI: launched with
                    // `-captureBagEnd`, the list scrolls to its last line, so the shot shows the end
                    // of the bag clear of the checkout bar. The list has to have laid out before it
                    // can scroll, and the capture waits far longer than this. Debug builds only.
                    .task {
                        guard
                            ProcessInfo.processInfo.arguments.contains("-captureBagEnd"),
                            let last = shop.bag.last?.id
                        else { return }
                        try? await Task.sleep(for: .seconds(2))
                        proxy.scrollTo(last, anchor: .bottom)
                    }
                    #endif
                    }
                }
            }
            .navigationTitle("Bag")
            .navigationDestination(for: ShopRoute.self) { route in
                if case .product(let product) = route {
                    ProductDetailView(product: product)
                }
            }
            .sheet(isPresented: $isPresentingCheckout) {
                checkoutSheet
            }
            .task {
                #if DEBUG
                // A hook for capturing the checkout sheet on CI: launched with `-captureCheckout`,
                // the bag opens the store's checkout once it has drawn. Debug builds only.
                guard ProcessInfo.processInfo.arguments.contains("-captureCheckout") else { return }
                try? await Task.sleep(for: .seconds(4))
                if shop.canStartCheckout { isPresentingCheckout = true }
                #endif
            }
            .task {
                #if DEBUG
                await moveFirstLineForCapture()
                #endif
            }
            .task {
                #if DEBUG
                await removeUnbuyableLineForCapture()
                #endif
            }
            .task {
                #if DEBUG
                // A hook for capturing a bag line's product on CI: launched with
                // `-captureBagProduct`, the bag opens its first line's product once it has drawn, so
                // the shot shows the way back from the bag. Debug builds only.
                guard ProcessInfo.processInfo.arguments.contains("-captureBagProduct") else { return }
                try? await Task.sleep(for: .seconds(3))
                if let first = shop.bag.first { path.append(ShopRoute.product(first.product)) }
                #endif
            }
            .alert(
                "Checkout could not open",
                isPresented: Binding(
                    get: { checkoutFailure != nil },
                    set: { if $0 == false { checkoutFailure = nil } }
                )
            ) {
                Button("OK", role: .cancel) { checkoutFailure = nil }
            } message: {
                Text(checkoutFailure ?? "")
            }
        }
    }

    /// The store's own checkout, presented by Shopify's Checkout Kit. Signing in and payment both
    /// happen inside this sheet; the app never sees a card or creates an order.
    @ViewBuilder
    private var checkoutSheet: some View {
        if let url = shop.handoff.checkoutURL {
            ShopifyCheckout(checkout: url)
                .title("Checkout")
                .onComplete { _ in
                    // Completion can arrive more than once for one checkout, so both the bag clear
                    // and the confirmation are keyed on the same id and happen at most once.
                    if shop.completeCheckout(id: url.absoluteString) {
                        didCompleteCheckout = true
                    }
                }
                .onDismiss {
                    isPresentingCheckout = false
                }
                .onFail { event in
                    checkoutFailure = Self.message(for: event.error)
                }
                .ignoresSafeArea()
        } else {
            ContentUnavailableView(
                "Checkout cannot be started",
                systemImage: "exclamationmark.triangle",
                description: Text(shop.handoff.message)
            )
        }
    }

    private static func message(for error: Error) -> String {
        let text = String(describing: error)
        return text.isEmpty
            ? "The store's checkout stopped before it opened."
            : "The store's checkout stopped before it opened: \(text)"
    }

    /// The acknowledgement after the store's checkout completes. The app never sees an order
    /// number, so this says what actually happened and points at the store's receipt.
    private var confirmation: some View {
        ContentUnavailableView {
            Label("Checkout complete", systemImage: "checkmark.circle.fill")
        } description: {
            Text("Ackermans has your order. Your receipt will arrive by email from the store.")
        } actions: {
            Button("Continue shopping") { didCompleteCheckout = false }
        }
    }

    private var lineCountLabel: String {
        let lines = shop.bag.count
        let items = shop.bagCount
        let lineWord = lines == 1 ? "1 line" : "\(lines) lines"
        let itemWord = items == 1 ? "1 item" : "\(items) items"
        return "\(lineWord), \(itemWord)"
    }

    private var checkoutBar: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Total")
                    .font(.headline)
                Spacer()
                Text(Money.zar(shop.bagTotal))
                    .font(.headline)
            }
            if dynamicTypeSize.isAccessibilitySize == false {
                checkoutExplanations
            }
            Button(shop.handoff.buttonTitle) {
                isPresentingCheckout = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .disabled(shop.canStartCheckout == false)
            // A button that cannot start says what is in the way, not what happens after it starts.
            .accessibilityHint(CheckoutHint.text(
                canStart: shop.canStartCheckout,
                bagIsEmpty: shop.isBagEmpty,
                missingLines: shop.missingBagProductIDs.count,
                outOfStockLines: shop.outOfStockLines.count,
                connectedMessage: shop.handoff.message
            ))
            .accessibilityIdentifier("bag-checkout")
            if dynamicTypeSize.isAccessibilitySize == false {
                Text(shop.handoff.message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .background(BrandTokens.ColorRole.surface)
        .overlay(alignment: .top) { Divider() }
    }

    /// What the bag cannot do and why, in the shopper's words. Drawn in the pinned bar at the
    /// default text size, and in the list at an accessibility size.
    @ViewBuilder
    private var checkoutExplanations: some View {
        VStack(spacing: 10) {
            if shop.bagTotalNotCounted > 0 {
                // The total is what can be bought, so it says what it leaves out and why.
                Text("The total does not include \(Money.zar(shop.bagTotalNotCounted)) for the \(unavailableCountWord) that cannot be bought.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("bag-total-exclusion")
            }
            if shop.missingBagProductIDs.isEmpty == false {
                Text(missingMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            if shop.outOfStockLines.isEmpty == false {
                Text(outOfStockMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            if let note = shop.bagRefreshNote {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    /// "line" or "lines", for the sentence under the total.
    private var unavailableCountWord: String {
        let count = shop.unavailableLines.count
        return count == 1 ? "line" : "lines"
    }

    /// Why a bag with a line the shop no longer has cannot be handed on, in the shopper's words.
    private var missingMessage: String {
        let count = shop.missingBagProductIDs.count
        let which = count == 1 ? "One line is" : "\(count) lines are"
        return "\(which) no longer in the shop, so the bag cannot be handed to a checkout until \(count == 1 ? "it is" : "they are") removed."
    }

    private var outOfStockMessage: String {
        let count = shop.outOfStockLines.count
        let which = count == 1 ? "One line is" : "\(count) lines are"
        return "\(which) out of stock, so the bag cannot be handed to a checkout until \(count == 1 ? "it is" : "they are") removed."
    }

    /// Moves a bag line to the wishlist in one action. The line only leaves the bag once the list
    /// has taken it: if the wishlist cannot be written the line stays and the bag says why, rather
    /// than a line being taken out and lost. The way back is the Undo beside the confirmation.
    private func moveToWishlist(_ line: BagLine) {
        movedWasAlreadySaved = wishlist.contains(line.product)
        guard wishlist.add(line.product) else {
            moveFailure = "Your wishlist could not be saved on this phone, so the line is still in your bag."
            return
        }
        shop.remove(lineIDs: [line.id])
        moveFailure = nil
        movedLine = line
    }

    /// Puts the line back in the bag and takes the save off, unless the shopper already had it saved
    /// before the move.
    private func undoMove(_ line: BagLine) {
        shop.restore(line)
        if movedWasAlreadySaved == false {
            wishlist.remove(line.product)
        }
        movedLine = nil
    }

    #if DEBUG
    /// A hook for capturing the move to the wishlist on CI: launched with
    /// `-captureBagMoveToWishlist`, the bag moves its first line once it has drawn, so the shot
    /// carries the confirmation and the line gone from the bag. Debug builds only.
    private func moveFirstLineForCapture() async {
        guard ProcessInfo.processInfo.arguments.contains("-captureBagMoveToWishlist") else { return }
        // The bag may still be filling from the store, so wait for a line rather than moving nothing.
        var attempts = 0
        while shop.bag.isEmpty, attempts < 30 {
            try? await Task.sleep(for: .seconds(1))
            attempts += 1
        }
        guard let line = shop.bag.first else { return }
        moveToWishlist(line)
    }
    /// A hook for capturing the removal and its Undo on CI: launched with `-captureBagRemove`,
    /// the bag takes its first line that cannot be bought out once it has drawn, so the shot carries
    /// the confirmation and the way back. Debug builds only.
    private func removeUnbuyableLineForCapture() async {
        guard ProcessInfo.processInfo.arguments.contains("-captureBagRemove") else { return }
        var attempts = 0
        while shop.bag.isEmpty, attempts < 30 {
            try? await Task.sleep(for: .seconds(1))
            attempts += 1
        }
        guard let line = shop.bag.first(where: { $0.isOutOfStock || shop.isMissingFromShop($0) }) else { return }
        removeLine(line)
    }
    #endif

    /// Takes a line out of the bag and keeps it, so the header can offer the way back.
    private func removeLine(_ line: BagLine) {
        removedLine = line
        shop.remove(lineIDs: [line.id])
    }

    /// Puts a removed line back, with the quantity it had.
    private func undoRemove(_ line: BagLine) {
        shop.restore(line)
        removedLine = nil
    }

    private func delete(at offsets: IndexSet) {
        let ids = Set(offsets.map { shop.bag[$0].id })
        shop.remove(lineIDs: ids)
    }
}

private struct BagLineRow: View {
    let line: BagLine
    /// What the visible "Save for later" button does. A tap, not a hidden swipe: a gesture a shopper
    /// has to know about is not simple.
    let onSaveForLater: () -> Void
    /// What the visible Remove does on a line that cannot be bought: takes it out of the bag and
    /// leaves the way back in the bag's own header.
    let onRemove: () -> Void

    @Environment(ShopStore.self) private var shop

    /// At an accessibility text size the thumbnail, the title and the stepper cannot share one row:
    /// the title is squeezed into a column three words wide and wraps to "Tou / ghe / es...". The row
    /// stacks instead, so the title gets the full width and the control sits under it.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    openProduct
                    quantityControl
                }
            } else {
                HStack(alignment: .center, spacing: 12) {
                    openProduct
                    Spacer()
                    quantityControl
                }
            }
            saveForLaterButton
        }
    }

    /// The way back into the product: the store's photo and the line's words, which open the page.
    ///
    /// At an accessibility text size the photo keeps its place but not its column: beside the words it
    /// took enough width that the title split a word down the middle ("Toughee / s"), so there it sits
    /// above them and the words get the width of the row.
    private var openProduct: some View {
        NavigationLink(value: ShopRoute.product(line.product)) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    thumbnail
                    summary
                }
            } else {
                HStack(alignment: .center, spacing: 12) {
                    thumbnail
                    summary
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("bag-line-open")
        .accessibilityLabel("Open \(line.product.title), size \(line.size)")
    }

    /// The quantity, and the way out of the bag for a line that cannot be bought.
    @ViewBuilder
    private var quantityControl: some View {
        if line.isOutOfStock || shop.isMissingFromShop(line) {
            // A line that cannot be bought has no working stepper, and a stepper shows no
            // count, so the number is written out where the control would be: without it the
            // bag's own "3 items" cannot be reconciled from the rows. The visible Remove is
            // what takes the line out of the bag now that the stepper cannot, so a line that
            // cannot be bought still leaves in one tap rather than a hidden swipe.
            VStack(spacing: 6) {
                Text("\(line.quantity)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .accessibilityIdentifier("bag-line-quantity")
                    .accessibilityLabel("Quantity \(line.quantity), cannot be changed")
                Button("Remove") {
                    onRemove()
                }
                .font(.caption)
                .buttonStyle(.borderless)
                .foregroundStyle(BrandTokens.ColorRole.accent)
                .accessibilityIdentifier("bag-line-remove")
                .accessibilityLabel("Remove \(line.product.title), size \(line.size) from the bag")
            }
            .frame(minWidth: 44, alignment: .trailing)
        } else {
            Stepper(
                "Quantity",
                value: Binding(
                    get: { line.quantity },
                    set: { shop.setQuantity($0, for: line.id) }
                ),
                in: 0...quantityCeiling
            )
            .labelsHidden()
            .accessibilityLabel("Quantity for \(line.product.title), size \(line.size)")
        }
    }

    /// The visible "Save for later" action. It sits under the whole line rather than inside the
    /// text column, so the words stay on one line with the heart beside them: squeezed into the
    /// narrow column the capsule wrapped them onto two lines, which reads as cramped.
    private var saveForLaterButton: some View {
        HStack(spacing: 0) {
            Button {
                onSaveForLater()
            } label: {
                Label("Save for later", systemImage: "heart")
                    .font(.caption)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityIdentifier("bag-save-for-later")
            Spacer(minLength: 0)
        }
    }

    /// The title, size and stock wording for a line. Kept separate from the row so the whole block
    /// is the tap target that opens the product, while the quantity control stays its own control.
    private var summary: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(line.product.title)
                // Three lines is the whole title at the sizes the shop is normally read at. At an
                // accessibility size the words are tall enough that three lines cut the title off
                // mid-word, so there the title takes the lines it needs.
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("bag-line-title")
            Text(line.size)
                .font(.caption)
                .foregroundStyle(.secondary)
            status
            Text(Money.zar(line.lineTotal))
                .font(.subheadline)
        }
        // The title gets the width and the quantity control takes its own: a status word must never
        // take a column out of the title, and a title must never be cut to "…" to make room for it.
        .frame(maxWidth: .infinity, alignment: .leading)
        .layoutPriority(1)
    }

    /// What the line's stock is, on its own line under the size, so it can never squeeze the title
    /// or break a word in half.
    @ViewBuilder
    private var status: some View {
        if shop.isMissingFromShop(line) {
            // The shop no longer has this product at all. Saying so is the difference between a bag
            // that looks broken and one that explains itself.
            Label("No longer in the shop", systemImage: "xmark.circle.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        } else if line.isOutOfStock {
            // Words rather than colour: the brand accent is green, which would read as good news on
            // a line that cannot be bought.
            Label("Out of stock", systemImage: "exclamationmark.circle.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        } else if let limit = line.quantityLimit, limit > 0, limit <= 5 {
            Text(limit == 1 ? "1 left" : "\(limit) left")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    /// The store's photo for this line, so the bag can be scanned by eye. It fills a 3:4 frame, the
    /// same treatment as the product page and the catalogue cards, and the frame follows the
    /// appearance. A line the store has no photo for shows nothing at all rather than an empty box.
    @ViewBuilder
    private var thumbnail: some View {
        if let imageURL = line.product.imageURL {
            BrandTokens.ColorRole.surfaceRaised
                .frame(width: 60, height: 80)
                .overlay {
                    AsyncImage(url: imageURL) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Color.clear
                    }
                }
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .accessibilityHidden(true)
        }
    }

    /// The stepper stops at the stock the store reported, or at nine when it reported nothing.
    private var quantityCeiling: Int {
        guard let limit = line.quantityLimit else { return 9 }
        return max(limit, 1)
    }
}

#Preview {
    BagView()
        .environment(ShopStore())
}
