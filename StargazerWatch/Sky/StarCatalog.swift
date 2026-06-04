import Foundation

struct CatalogStar: Decodable {
    let name: String
    let ra: Double      // hours, J2000
    let dec: Double     // degrees, J2000
    let mag: Double
}

enum StarCatalog {

    /// Loaded once at startup from the bundled JSON.
    static let stars: [SkyObject] = load()

    private static func load() -> [SkyObject] {
        guard let url = Bundle.main.url(forResource: "stars", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            assertionFailure("stars.json missing from bundle")
            return []
        }
        do {
            let decoded = try JSONDecoder().decode([CatalogStar].self, from: data)
            return decoded.map {
                SkyObject(id: "star:\($0.name)",
                          name: $0.name,
                          kind: .star,
                          magnitude: $0.mag,
                          raHours: $0.ra,
                          decDegrees: $0.dec)
            }
        } catch {
            assertionFailure("stars.json decode failed: \(error)")
            return []
        }
    }
}
