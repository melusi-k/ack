import SwiftUI

/// One category a filter can narrow to: the site's own wording and the store collection it means.
struct FilterCategory: Identifiable, Hashable, Sendable {
    let title: String
    let handle: String

    var id: String { handle }
}

/// The filters the PRD names: category, size, price and availability, plus the order of the results. One sheet
/// serves both screens: the search screen narrows its own results, and the catalogue narrows the
/// collection it is showing. Nothing is applied until the shopper asks for the results, so a half-made
/// choice never hides products they were looking at.
struct FilterSheet: View {
    @Binding var filter: ProductFilter
    /// What the sheet narrows, in the shopper's words, so the button says what it does.
    let subject: String
    /// The categories this screen can narrow to. Empty when the screen is already inside one, which
    /// is the catalogue's case: the pill above it is the category, and offering it again would be a
    /// second way to say the same thing.
    var categories: [FilterCategory] = []
    /// The sizes this sheet offers, in the order it draws them. The screens that show it pass the
    /// sizes the products in front of the shopper carry, so a department that sells baby, kids' or
    /// shoe sizes can be narrowed by them; `FilterSizes.standard` is what a screen that has loaded
    /// nothing offers.
    var sizes: [String] = FilterSizes.standard
    /// What to load when the shopper accepts the filters.
    let apply: () async -> Void

    @Environment(\.dismiss) private var dismiss

    private let ranges = [
        PriceRange(minimum: 0, maximum: 150),
        PriceRange(minimum: 150, maximum: 300),
        PriceRange(minimum: 300, maximum: 500),
        PriceRange(minimum: 500)
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Sort") {
                    Picker("Order", selection: $filter.sort) {
                        ForEach(ProductSort.allCases) { sort in
                            Text(sort.title).tag(sort)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                if categories.isEmpty == false {
                    Section("Category") {
                        Button {
                            filter.collectionHandle = nil
                        } label: {
                            HStack {
                                Text("All categories")
                                Spacer()
                                if filter.collectionHandle == nil {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .accessibilityAddTraits(filter.collectionHandle == nil ? .isSelected : [])

                        ForEach(categories) { category in
                            Button {
                                filter.collectionHandle = filter.collectionHandle == category.handle
                                    ? nil
                                    : category.handle
                            } label: {
                                HStack {
                                    Text(category.title)
                                    Spacer()
                                    if filter.collectionHandle == category.handle {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                            .accessibilityAddTraits(filter.collectionHandle == category.handle ? .isSelected : [])
                        }
                    }
                }

                Section("Size") {
                    ForEach(sizes, id: \.self) { size in
                        Button {
                            filter.toggleSize(size)
                        } label: {
                            HStack {
                                Text(size)
                                Spacer()
                                if filter.sizes.contains(size) {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .accessibilityAddTraits(filter.sizes.contains(size) ? .isSelected : [])
                    }
                }

                Section("Price") {
                    ForEach(ranges, id: \.self) { range in
                        Button {
                            filter.priceRange = filter.priceRange == range ? nil : range
                        } label: {
                            HStack {
                                Text(range.title)
                                Spacer()
                                if filter.priceRange == range {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .accessibilityAddTraits(filter.priceRange == range ? .isSelected : [])
                    }
                }

                Section("Availability") {
                    Toggle("In stock only", isOn: $filter.inStockOnly)
                }

                Section {
                    Button("Clear filters") {
                        filter.clear()
                    }
                    .disabled(filter.isClear)
                    .accessibilityHint(filter.isClear ? "No filters are set, so there is nothing to clear." : "")
                }
            }
            .navigationTitle("Filters")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Show \(subject)") {
                        Task { await apply() }
                        dismiss()
                    }
                }
            }
        }
    }
}
