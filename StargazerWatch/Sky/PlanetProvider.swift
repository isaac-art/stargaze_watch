import Foundation

/// Recomputes Sun, Moon, and the five naked-eye planets for a given instant.
enum PlanetProvider {

    private static let planetNames = ["Mercury", "Venus", "Mars", "Jupiter", "Saturn"]

    // Rough apparent magnitudes — good enough for the brightness weighting in
    // SkyEngine (exact values vary with phase/distance but the ranking holds).
    private static let planetMags: [String: Double] = [
        "Mercury": -0.2, "Venus": -4.0, "Mars": 0.7, "Jupiter": -2.2, "Saturn": 0.5,
    ]

    static func bodies(at date: Date) -> [SkyObject] {
        let jd = Astronomy.julianDay(date)
        var result: [SkyObject] = []

        let sun = Astronomy.sunEquatorial(julianDay: jd)
        result.append(SkyObject(id: "sun", name: "Sun", kind: .sun,
                                magnitude: -26.7,
                                raHours: sun.raHours, decDegrees: sun.decDeg))

        let moon = Astronomy.moonEquatorial(julianDay: jd)
        result.append(SkyObject(id: "moon", name: "Moon", kind: .moon,
                                magnitude: -11.0,
                                raHours: moon.raHours, decDegrees: moon.decDeg))

        for name in planetNames {
            let p = Astronomy.planetEquatorial(name, julianDay: jd)
            result.append(SkyObject(id: "planet:\(name)", name: name, kind: .planet,
                                    magnitude: planetMags[name] ?? 1.0,
                                    raHours: p.raHours, decDegrees: p.decDeg))
        }
        return result
    }
}
