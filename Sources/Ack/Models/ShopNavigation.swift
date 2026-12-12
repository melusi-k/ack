import Foundation

/// One subcategory of a department: the site's wording and the collection handle its nav link
/// points at.
struct ShopSubcategory: Identifiable, Hashable, Sendable {
    let title: String
    let handle: String

    var id: String { handle }
}

/// One department: the site's wording, the store collection that holds the department, and the
/// subcategories the site lists under it.
struct ShopDepartment: Identifiable, Hashable, Sendable {
    let title: String
    let handle: String
    let subcategories: [ShopSubcategory]

    var id: String { handle }
}

/// The Shop pill row, taken from the site's own mega nav rather than from a list the app invents.
///
/// Read from the desktop mega nav on `https://www.ackermans.co.za/` on 11 December 2026: the nine
/// departments that have products, in the site's order, with the subcategories the site lists under
/// each one, in the site's order. Every handle below was checked against the live store and returned
/// products; the counts are in the issue that introduced this table.
///
/// Deliberately absent:
/// - Promotions. Its department collection returns no products, and a pill that shows nothing is the
///   defect this table replaces. Its subcategories are still reachable where a department lists them.
/// - Homeware > Sale and Cell & Tech > Gaming and Media. Their nav links are pages (`/pages/homeware`,
///   `/pages/connect`), not collections, so they have no handle to query. No department handle is
///   substituted for them.
///
/// This is data, not a taxonomy: a renamed department or a new collection is an edit here, and no
/// screen decides what a product belongs to by matching these names.
enum ShopNavigation {
    static let departments: [ShopDepartment] = [
        ShopDepartment(title: "Men", handle: "mens", subcategories: [
            ShopSubcategory(title: "New Arrivals", handle: "mens-new-arrivals"),
            ShopSubcategory(title: "Sale", handle: "mens-sale"),
            ShopSubcategory(title: "Clothing", handle: "mens-clothing"),
            ShopSubcategory(title: "Shoes", handle: "mens-shoes-1")
        ]),
        ShopDepartment(title: "Women", handle: "women", subcategories: [
            ShopSubcategory(title: "New Arrivals", handle: "women-new-arrivals"),
            ShopSubcategory(title: "Sale", handle: "womens-sale"),
            ShopSubcategory(title: "Promotions", handle: "women-promotions"),
            ShopSubcategory(title: "Clothing", handle: "women-clothing"),
            ShopSubcategory(title: "Lingerie & Sleepwear", handle: "women-lingerie-sleepwear"),
            ShopSubcategory(title: "Shoes", handle: "women-shoes"),
            ShopSubcategory(title: "Accessories", handle: "women-accessories")
        ]),
        ShopDepartment(title: "Beauty", handle: "beauty", subcategories: [
            ShopSubcategory(title: "Baby & Kids", handle: "beauty-baby-kids"),
            ShopSubcategory(title: "Makeup", handle: "beauty-makeup"),
            ShopSubcategory(title: "Skincare & Body", handle: "beauty-skincare-body"),
            ShopSubcategory(title: "Beauty Accessories", handle: "beauty-beauty-accessories"),
            ShopSubcategory(title: "Fragrance", handle: "beauty-fragrance"),
            ShopSubcategory(title: "Shop By Brand", handle: "beauty-shop-by-brand")
        ]),
        ShopDepartment(title: "Baby", handle: "shop-all-baby", subcategories: [
            ShopSubcategory(title: "New Arrivals", handle: "baby-new-arrivals"),
            ShopSubcategory(title: "Sale", handle: "baby-sale"),
            ShopSubcategory(title: "Promotions", handle: "baby-promotions"),
            ShopSubcategory(title: "The ABC Edit", handle: "the-abc-edit"),
            ShopSubcategory(title: "Newborn", handle: "baby-newborn"),
            ShopSubcategory(title: "Boys 3-36 Months", handle: "baby-boys-3-36-months"),
            ShopSubcategory(title: "Girls 3-36 Months", handle: "baby-girls-3-36-months"),
            ShopSubcategory(title: "Baby Essentials", handle: "baby-baby-essentials")
        ]),
        ShopDepartment(title: "Kids", handle: "kids", subcategories: [
            ShopSubcategory(title: "New Arrivals", handle: "kids-new-arrivals"),
            ShopSubcategory(title: "Sale", handle: "kids-sale"),
            ShopSubcategory(title: "Promotions", handle: "kids-promotions"),
            ShopSubcategory(title: "Boys 2- 9 Years", handle: "kids-younger-boys"),
            ShopSubcategory(title: "Boys 7- 15 Years", handle: "kids-older-boys"),
            ShopSubcategory(title: "Girls 2- 9 Years", handle: "kids-younger-girls"),
            ShopSubcategory(title: "Girls 7- 15 Years", handle: "kids-older-girls"),
            ShopSubcategory(title: "The Character Shop", handle: "the-character-shop")
        ]),
        ShopDepartment(title: "CUBE", handle: "teens", subcategories: [
            ShopSubcategory(title: "New Arrivals", handle: "teens-new-arrivals"),
            ShopSubcategory(title: "Sale", handle: "teens-sale"),
            ShopSubcategory(title: "Promotions", handle: "teens-promotions"),
            ShopSubcategory(title: "CUBE Male", handle: "teens-teen-boys"),
            ShopSubcategory(title: "CUBE Female", handle: "teens-teen-girls"),
            ShopSubcategory(title: "CUBE Tech Accessories", handle: "cube-tech-accessories")
        ]),
        ShopDepartment(title: "School", handle: "kids-school", subcategories: [
            ShopSubcategory(title: "Boys Uniform", handle: "school-boys-uniform"),
            ShopSubcategory(title: "Girls Uniform", handle: "school-girls-uniform"),
            ShopSubcategory(title: "School Shoes", handle: "school-school-shoes"),
            ShopSubcategory(title: "Bags & Accessories", handle: "school-bags-accessories"),
            ShopSubcategory(title: "School Stationery", handle: "school-school-stationery")
        ]),
        ShopDepartment(title: "Homeware", handle: "homeware", subcategories: [
            ShopSubcategory(title: "New Arrivals", handle: "homeware-new-arrivals"),
            ShopSubcategory(title: "Bathroom", handle: "homeware-bathroom"),
            ShopSubcategory(title: "Decor & Living", handle: "homeware-party-decorations"),
            ShopSubcategory(title: "Drinkware & Lunchboxes", handle: "kids-school-drinkware-lunchboxes")
        ]),
        ShopDepartment(title: "Cell & Tech", handle: "connect", subcategories: [
            ShopSubcategory(title: "Cellphones", handle: "connect-cellphones"),
            ShopSubcategory(title: "Tablets & Laptops", handle: "connect-tablets-laptops"),
            ShopSubcategory(title: "Tech Accessories", handle: "tech-accessories"),
            ShopSubcategory(title: "Smart Home", handle: "connect-smart-home"),
            ShopSubcategory(title: "Shop By Price", handle: "connect-shop-by-price"),
            ShopSubcategory(title: "Shop By Network", handle: "shop-by-network")
        ])
    ]

    /// The department a handle belongs to, if it is one of the departments.
    /// The curated shops: rules over the live catalogue, not collections the store happens to have
    /// made. Each one is data, with the rule in words next to it.
    ///
    /// Counted against the store's own product feed on 12 December 2026 (products / in stock then):
    /// Under R100 2 835 / 2 430, Kids Under R100 939 / 812, Baby Under R150 1 070 / 968,
    /// Homeware Under R300 90 / 90, The Summer Shop 453 / 387. The counts move with the catalogue;
    /// the same feed's collection list claims 2 857 for The Summer Shop, which counts products that
    /// are not published to the channel this app reads, so the reachable number is the lower one.
    ///
    /// A rule that stops returning products is a rule to change, not a bug to hide.
    static let shops: [ShopRule] = [
        ShopRule(
            title: "Under R100",
            scope: nil,
            maxPrice: 99.99,
            inStockOnly: true,
            plainWords: "Every product in the shop priced at R99.99 or less, in stock. The only shop that reads the whole catalogue."
        ),
        ShopRule(
            title: "Kids Under R100",
            scope: "kids",
            maxPrice: 99.99,
            inStockOnly: true,
            plainWords: "Products in the Kids department priced at R99.99 or less, in stock."
        ),
        ShopRule(
            title: "Baby Under R150",
            scope: "shop-all-baby",
            maxPrice: 149.99,
            inStockOnly: true,
            plainWords: "Products in the Baby department priced at R149.99 or less, in stock."
        ),
        ShopRule(
            title: "Homeware Under R300",
            scope: "homeware",
            maxPrice: 299.99,
            inStockOnly: true,
            plainWords: "Products in the Homeware department priced at R299.99 or less, in stock."
        ),
        ShopRule(
            title: "The Summer Shop",
            scope: "the-summer-shop",
            maxPrice: nil,
            inStockOnly: false,
            plainWords: "The store's own Summer Shop collection as it stands. A handle set: the one shop here that borrows the store's list instead of curating its own."
        )
    ]

    static func department(for handle: String?) -> ShopDepartment? {
        guard let handle else { return nil }
        return departments.first { $0.handle == handle }
    }
}
