import Foundation

struct SkyBody {
    let name: String
    let kind: SkyObjectKind
    let azimuth: Double
    let altitude: Double
    var magnitude: Double = 0
}

struct MoonRender {
    let azimuth: Double
    let altitude: Double
    let illumination: Double   // 0 = new, 1 = full
    let waxing: Bool
}

/// Everything the sky canvas needs, in sky coordinates (az/alt).
/// Recomputed slowly (every couple seconds) — these move at most ~0.5°/min.
struct SkyScene {
    let sun: SkyBody
    let sunIsUp: Bool
    let moon: MoonRender
    let planets: [SkyBody]
    let stars: [SkyBody]
    /// Ordered samples of the ecliptic (the line Sun/Moon/planets ride along).
    let ecliptic: [(az: Double, alt: Double)]

    static func compute(date: Date, latitude: Double, longitude: Double) -> SkyScene {
        let jd = Astronomy.julianDay(date)

        func horizontal(_ eq: (raHours: Double, decDeg: Double)) -> (Double, Double) {
            let h = CoordinateConverter.equatorialToHorizontal(
                raHours: eq.raHours, decDegrees: eq.decDeg,
                latitudeDeg: latitude, longitudeEastDeg: longitude, date: date)
            return (h.altitude, h.azimuth)
        }

        let sunEq = Astronomy.sunEquatorial(julianDay: jd)
        let (sunAlt, sunAz) = horizontal(sunEq)

        let moonEq = Astronomy.moonEquatorial(julianDay: jd)
        let (moonAlt, moonAz) = horizontal(moonEq)
        let phase = Astronomy.moonPhase(julianDay: jd)

        var planets: [SkyBody] = []
        for name in ["Mercury", "Venus", "Mars", "Jupiter", "Saturn"] {
            let (alt, az) = horizontal(Astronomy.planetEquatorial(name, julianDay: jd))
            planets.append(SkyBody(name: name, kind: .planet, azimuth: az, altitude: alt))
        }

        var stars: [SkyBody] = []
        for s in StarCatalog.stars {
            let (alt, az) = horizontal((s.raHours, s.decDegrees))
            stars.append(SkyBody(name: s.name, kind: .star,
                                 azimuth: az, altitude: alt, magnitude: s.magnitude))
        }

        var ecliptic: [(az: Double, alt: Double)] = []
        for lonDeg in stride(from: 0.0, through: 360.0, by: 4.0) {
            let eq = Astronomy.eclipticToEquatorial(lonDeg: lonDeg, latDeg: 0)
            let (alt, az) = horizontal(eq)
            ecliptic.append((az, alt))
        }

        return SkyScene(
            sun: SkyBody(name: "Sun", kind: .sun, azimuth: sunAz, altitude: sunAlt),
            sunIsUp: sunAlt > -0.83,   // standard horizon dip for "daytime"
            moon: MoonRender(azimuth: moonAz, altitude: moonAlt,
                             illumination: phase.illumination, waxing: phase.waxing),
            planets: planets,
            stars: stars,
            ecliptic: ecliptic)
    }
}
