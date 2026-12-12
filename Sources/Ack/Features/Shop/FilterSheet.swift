import SwiftUI

/// The filters the PRD names: size, price and availability, plus the order of the results. One sheet
/// serves both screens: the search screen narrows its own results, and the catalogue narrows the
/// collection it is showing. Nothing is applied until the shopper asks for the results, so a half-made
/// choice never hides products they were looking at.
struct FilterSheet: View {
    @Binding var filter: ProductFilter
    /// What the sheet narrows, in the shopper's words, so the button says what it does.
    let subject: String
    /// What to load when the shopper accepts the filters.
    let apply: () async -> Void

    @Environment(\.dismiss) private var dismiss

    /// The sizes a shopper looks for first. The store's own size lists are wider; the search text is
    /// what reaches the rest.
    private let sizes = ["XS", "S", "M", "L", "XL", "6", "8", "10", "12", "14", "16"]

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
