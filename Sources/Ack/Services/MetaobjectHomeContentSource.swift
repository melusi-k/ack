import Foundation

/// One Storefront API call, as the metaobject source needs it.
///
/// Kept this small so the source can be tested against a recorded response, with no network and
/// no shop. The live adapter wraps `ShopifyStorefrontClient`.
protocol StorefrontDataLoading: Sendable {
    func load(query: String, variables: [String: StorefrontVariable]) async throws -> Data
}

enum StorefrontVariable: Encodable, Sendable, Equatable {
    case string(String)
    case integer(Int)

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value): try container.encode(value)
        case .integer(let value): try container.encode(value)
        }
    }
}

/// Reads the home screen from a `home_block` metaobject definition in the shop.
///
/// Needs the `unauthenticated_read_metaobjects` scope on the Storefront access token, and the
/// definition the owner creates with these fields: `kind` (choice: hero, promo, carousel,
/// category strip), `heading` (text), `image` (file), `mobile_image` (file, optional - the artwork a
/// phone gets, for a block whose desktop artwork is a wide strip), `link` (url), `position`
/// (integer), `active` (boolean). An entry that is inactive, or has no kind or no heading, is
/// skipped rather than drawn half-empty.
struct MetaobjectHomeContentSource: HomeContentSource {
    static let definitionType = "home_block"

    static let query = """
    query HomeBlocks($type: String!, $first: Int!) {
      metaobjects(type: $type, first: $first) {
        nodes {
          id
          handle
          fields {
            key
            value
            type
            reference {
              ... on MediaImage { image { url altText } }
            }
          }
        }
      }
    }
    """

    let loader: any StorefrontDataLoading
    var limit: Int = 50

    func blocks() async throws -> [HomeBlock] {
        let data: Data
        do {
            data = try await loader.load(
                query: Self.query,
                variables: ["type": .string(Self.definitionType), "first": .integer(limit)]
            )
        } catch {
            throw HomeContentError.storeUnreadable
        }
        return try Self.decode(data)
    }

    /// Turns a metaobjects response into blocks. Separate from the request so the payload
    /// contract is tested without a network.
    static func decode(_ data: Data) throws -> [HomeBlock] {
        let response: Response
        do {
            response = try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw HomeContentError.storeUnreadable
        }

        return response.data.metaobjects.nodes
            .compactMap { node -> HomeBlock? in
                let fields = Dictionary(
                    node.fields.map { ($0.key, $0) },
                    uniquingKeysWith: { first, _ in first }
                )

                if let active = fields["active"]?.value?.lowercased(),
                   active == "false" || active == "0" {
                    return nil
                }
                guard let kindValue = fields["kind"]?.value,
                      let kind = HomeBlock.Kind(loosely: kindValue)
                else { return nil }

                let heading = (fields["heading"]?.value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                guard heading.isEmpty == false else { return nil }

                let imageURL = fields["image"].flatMap(Self.url(of:))
                let mobileImageURL = fields["mobile_image"].flatMap(Self.url(of:))
                let linkURL = fields["link"]?.value.flatMap { URL(string: $0) }
                let position = fields["position"]?.value.flatMap { Int($0) } ?? 0

                return HomeBlock(
                    kind: kind,
                    heading: heading,
                    imageURL: imageURL,
                    mobileImageURL: mobileImageURL,
                    linkURL: linkURL,
                    collectionHandle: linkURL.flatMap(Self.collectionHandle(in:)),
                    tiles: [],
                    position: position
                )
            }
            .sorted { $0.position < $1.position }
    }

    /// The artwork behind an image field: a MediaImage reference when the shop uses one, or a plain
    /// URL typed into the field.
    private static func url(of field: Response.Field) -> URL? {
        if let url = field.reference?.image?.url, let parsed = URL(string: url) {
            return parsed
        }
        guard let value = field.value, value.hasPrefix("http") else { return nil }
        return URL(string: value)
    }

    /// `/collections/new-arrivals` names a collection the carousel can read products from.
    static func collectionHandle(in url: URL) -> String? {
        let parts = url.path.split(separator: "/").map(String.init)
        guard parts.count >= 2, parts[0] == "collections" else { return nil }
        return parts[1]
    }
}

private struct Response: Decodable {
    let data: Payload

    struct Payload: Decodable {
        let metaobjects: Connection
    }

    struct Connection: Decodable {
        let nodes: [Node]
    }

    struct Node: Decodable {
        let id: String
        let handle: String?
        let fields: [Field]
    }

    struct Field: Decodable {
        let key: String
        let value: String?
        let reference: Reference?
    }

    struct Reference: Decodable {
        let image: Image?
    }

    struct Image: Decodable {
        let url: String
        let altText: String?
    }
}
