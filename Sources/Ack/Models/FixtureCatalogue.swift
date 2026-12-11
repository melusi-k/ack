import Foundation

extension Product {
    /// The catalogue the fixture storefront client serves. It stands in for the live store while no
    /// shop domain or Storefront token is configured, and it is labelled as sample data wherever it
    /// is shown. The products, prices and stock levels are representative, not Ackermans' own.
    static let fixtureCatalogue: [Product] = [
        Product(
            id: "fixture-women-1",
            handle: "wrap-dress",
            title: "Wrap dress",
            collection: .womenswear,
            price: 349.99,
            sizes: ["S", "M", "L"],
            descriptionText: "A soft jersey wrap dress with a tie waist and a midi hem.",
            variants: [
                ProductVariant(id: "fixture-women-1-S", size: "S", isAvailable: true, quantityAvailable: 6),
                ProductVariant(id: "fixture-women-1-M", size: "M", isAvailable: true, quantityAvailable: 2),
                ProductVariant(id: "fixture-women-1-L", size: "L", isAvailable: false, quantityAvailable: 0)
            ]
        ),
        Product(
            id: "fixture-women-2",
            handle: "denim-jacket",
            title: "Denim jacket",
            collection: .womenswear,
            price: 449.99,
            compareAtPrice: 599.99,
            sizes: ["S", "M", "L"],
            descriptionText: "A classic mid-wash denim jacket with a button front.",
            variants: [
                ProductVariant(id: "fixture-women-2-S", size: "S", isAvailable: true, quantityAvailable: 3),
                ProductVariant(id: "fixture-women-2-M", size: "M", isAvailable: true, quantityAvailable: 8),
                ProductVariant(id: "fixture-women-2-L", size: "L", isAvailable: true, quantityAvailable: 1)
            ]
        ),
        Product(
            id: "fixture-women-3",
            handle: "pleated-skirt",
            title: "Pleated skirt",
            collection: .womenswear,
            price: 279.99,
            sizes: ["6", "8", "10", "12"],
            descriptionText: "A knee-length pleated skirt with an elasticated waist.",
            variants: [
                ProductVariant(id: "fixture-women-3-6", size: "6", isAvailable: true, quantityAvailable: 5),
                ProductVariant(id: "fixture-women-3-8", size: "8", isAvailable: true, quantityAvailable: 4),
                ProductVariant(id: "fixture-women-3-10", size: "10", isAvailable: false, quantityAvailable: 0),
                ProductVariant(id: "fixture-women-3-12", size: "12", isAvailable: true, quantityAvailable: 2)
            ]
        ),
        Product(
            id: "fixture-women-4",
            handle: "knit-cardigan",
            title: "Knit cardigan",
            collection: .womenswear,
            price: 319.99,
            sizes: ["S", "M", "L"],
            descriptionText: "A fine-knit cardigan that layers over a tee.",
            variants: [
                ProductVariant(id: "fixture-women-4-S", size: "S", isAvailable: true, quantityAvailable: 7),
                ProductVariant(id: "fixture-women-4-M", size: "M", isAvailable: true, quantityAvailable: 5),
                ProductVariant(id: "fixture-women-4-L", size: "L", isAvailable: true, quantityAvailable: 3)
            ]
        ),
        Product(
            id: "fixture-men-1",
            handle: "cotton-tee",
            title: "Cotton crew tee",
            collection: .menswear,
            price: 129.99,
            sizes: ["S", "M", "L", "XL"],
            descriptionText: "A plain cotton crew-neck tee with a regular fit.",
            variants: [
                ProductVariant(id: "fixture-men-1-S", size: "S", isAvailable: true, quantityAvailable: 9),
                ProductVariant(id: "fixture-men-1-M", size: "M", isAvailable: true, quantityAvailable: 12),
                ProductVariant(id: "fixture-men-1-L", size: "L", isAvailable: true, quantityAvailable: 4),
                ProductVariant(id: "fixture-men-1-XL", size: "XL", isAvailable: false, quantityAvailable: 0)
            ]
        ),
        Product(
            id: "fixture-men-2",
            handle: "chino-shorts",
            title: "Chino shorts",
            collection: .menswear,
            price: 249.99,
            sizes: ["30", "32", "34", "36"],
            isAvailable: false,
            descriptionText: "Cotton chino shorts with a button fly and side pockets.",
            variants: [
                ProductVariant(id: "fixture-men-2-30", size: "30", isAvailable: false, quantityAvailable: 0),
                ProductVariant(id: "fixture-men-2-32", size: "32", isAvailable: false, quantityAvailable: 0),
                ProductVariant(id: "fixture-men-2-34", size: "34", isAvailable: false, quantityAvailable: 0),
                ProductVariant(id: "fixture-men-2-36", size: "36", isAvailable: false, quantityAvailable: 0)
            ]
        ),
        Product(
            id: "fixture-men-3",
            handle: "oxford-shirt",
            title: "Oxford shirt",
            collection: .menswear,
            price: 379.99,
            sizes: ["S", "M", "L"],
            descriptionText: "A long-sleeve oxford shirt with a button-down collar.",
            variants: [
                ProductVariant(id: "fixture-men-3-S", size: "S", isAvailable: true, quantityAvailable: 2),
                ProductVariant(id: "fixture-men-3-M", size: "M", isAvailable: true, quantityAvailable: 6),
                ProductVariant(id: "fixture-men-3-L", size: "L", isAvailable: true, quantityAvailable: 4)
            ]
        ),
        Product(
            id: "fixture-kids-1",
            handle: "kids-hoodie",
            title: "Kids hoodie",
            collection: .kids,
            price: 199.99,
            sizes: ["3-4Y", "5-6Y", "7-8Y"],
            descriptionText: "A brushed-back hoodie with a kangaroo pocket.",
            variants: [
                ProductVariant(id: "fixture-kids-1-3", size: "3-4Y", isAvailable: true, quantityAvailable: 5),
                ProductVariant(id: "fixture-kids-1-5", size: "5-6Y", isAvailable: true, quantityAvailable: 3),
                ProductVariant(id: "fixture-kids-1-7", size: "7-8Y", isAvailable: false, quantityAvailable: 0)
            ]
        ),
        Product(
            id: "fixture-kids-2",
            handle: "school-socks",
            title: "School socks (3 pack)",
            collection: .kids,
            price: 59.99,
            descriptionText: "Three pairs of grey school socks.",
            variants: [
                ProductVariant(id: "fixture-kids-2-one", size: nil, isAvailable: true, quantityAvailable: 20)
            ]
        ),
        Product(
            id: "fixture-kids-3",
            handle: "school-trousers",
            title: "School trousers",
            collection: .kids,
            price: 179.99,
            sizes: ["5-6Y", "7-8Y", "9-10Y"],
            descriptionText: "Pleat-front school trousers with an adjustable waist.",
            variants: [
                ProductVariant(id: "fixture-kids-3-5", size: "5-6Y", isAvailable: true, quantityAvailable: 6),
                ProductVariant(id: "fixture-kids-3-7", size: "7-8Y", isAvailable: true, quantityAvailable: 4),
                ProductVariant(id: "fixture-kids-3-9", size: "9-10Y", isAvailable: true, quantityAvailable: 2)
            ]
        ),
        Product(
            id: "fixture-home-1",
            handle: "bath-towel",
            title: "Bath towel",
            collection: .homeware,
            price: 89.99,
            descriptionText: "A 500 gsm cotton bath towel.",
            variants: [
                ProductVariant(id: "fixture-home-1-one", size: nil, isAvailable: true, quantityAvailable: 14)
            ]
        ),
        Product(
            id: "fixture-home-2",
            handle: "woven-throw",
            title: "Woven throw",
            collection: .homeware,
            price: 299.99,
            descriptionText: "A woven cotton throw for a couch or bed.",
            variants: [
                ProductVariant(id: "fixture-home-2-one", size: nil, isAvailable: true, quantityAvailable: 1)
            ]
        )
    ]
}
