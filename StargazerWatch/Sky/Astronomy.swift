import Foundation

/// Native ephemeris. No external dependencies.
///
/// Accuracy budget: the magnetometer/attitude error on Apple Watch is on the
/// order of several degrees, so anything here that is good to ~0.1° is far
/// more than sufficient. Sources:
///   - Planets/Sun: Standish "Keplerian Elements for Approximate Positions of
///     the Major Planets" (JPL), valid 1800–2050, ~0.01–0.1° geocentric.
///   - Moon: Schlyter's compact lunar theory, ~1–2 arcmin.
///   - Sidereal time: Meeus, Astronomical Algorithms, eq. 12.4.
enum Astronomy {

    static let deg2rad = Double.pi / 180.0
    static let rad2deg = 180.0 / Double.pi

    // MARK: - Time

    /// Julian Day (UT) for a given Date.
    static func julianDay(_ date: Date) -> Double {
        // Unix epoch 1970-01-01T00:00:00Z == JD 2440587.5
        return date.timeIntervalSince1970 / 86400.0 + 2440587.5
    }

    /// Greenwich Mean Sidereal Time in degrees [0, 360).
    static func gmstDegrees(julianDay jd: Double) -> Double {
        let d = jd - 2451545.0
        let t = d / 36525.0
        var g = 280.46061837
            + 360.98564736629 * d
            + 0.000387933 * t * t
            - (t * t * t) / 38710000.0
        g = g.truncatingRemainder(dividingBy: 360.0)
        if g < 0 { g += 360.0 }
        return g
    }

    /// Local Mean Sidereal Time in degrees [0, 360). longitudeEast positive.
    static func lmstDegrees(julianDay jd: Double, longitudeEastDeg lon: Double) -> Double {
        var l = gmstDegrees(julianDay: jd) + lon
        l = l.truncatingRemainder(dividingBy: 360.0)
        if l < 0 { l += 360.0 }
        return l
    }

    // MARK: - Keplerian planets (Standish)

    struct Elements {
        let a, e, i, L, peri, node: Double          // value at J2000
        let aR, eR, iR, LR, periR, nodeR: Double      // rate per Julian century
    }

    // a [AU], angles [deg], rates per century.
    private static let elements: [String: Elements] = [
        "Mercury": Elements(a: 0.38709927, e: 0.20563593, i: 7.00497902,
                            L: 252.25032350, peri: 77.45779628, node: 48.33076593,
                            aR: 0.00000037, eR: 0.00001906, iR: -0.00594749,
                            LR: 149472.67411175, periR: 0.16047689, nodeR: -0.12534081),
        "Venus": Elements(a: 0.72333566, e: 0.00677672, i: 3.39467605,
                          L: 181.97909950, peri: 131.60246718, node: 76.67984255,
                          aR: 0.00000390, eR: -0.00004107, iR: -0.00078890,
                          LR: 58517.81538729, periR: 0.00268329, nodeR: -0.27769418),
        "Earth": Elements(a: 1.00000261, e: 0.01671123, i: -0.00001531,
                          L: 100.46457166, peri: 102.93768193, node: 0.0,
                          aR: 0.00000562, eR: -0.00004392, iR: -0.01294668,
                          LR: 35999.37244981, periR: 0.32327364, nodeR: 0.0),
        "Mars": Elements(a: 1.52371034, e: 0.09339410, i: 1.84969142,
                         L: -4.55343205, peri: -23.94362959, node: 49.55953891,
                         aR: 0.00001847, eR: 0.00007882, iR: -0.00813131,
                         LR: 19140.30268499, periR: 0.44441088, nodeR: -0.29257343),
        "Jupiter": Elements(a: 5.20288700, e: 0.04838624, i: 1.30439695,
                            L: 34.39644051, peri: 14.72847983, node: 100.47390909,
                            aR: -0.00011607, eR: -0.00013253, iR: -0.00183714,
                            LR: 3034.74612775, periR: 0.21252668, nodeR: 0.20469106),
        "Saturn": Elements(a: 9.53667594, e: 0.05386179, i: 2.48599187,
                           L: 49.95424423, peri: 92.59887831, node: 113.66242448,
                           aR: -0.00125060, eR: -0.00050991, iR: 0.00193609,
                           LR: 1222.49362201, periR: -0.41897216, nodeR: -0.28867794),
    ]

    private static func norm360(_ x: Double) -> Double {
        var v = x.truncatingRemainder(dividingBy: 360.0)
        if v < 0 { v += 360.0 }
        return v
    }

    /// Heliocentric ecliptic rectangular coordinates (J2000), AU.
    private static func helioEcliptic(_ name: String, centuriesTT t: Double) -> (x: Double, y: Double, z: Double) {
        let el = elements[name]!
        let a = el.a + el.aR * t
        let e = el.e + el.eR * t
        let inc = (el.i + el.iR * t) * deg2rad
        let L = norm360(el.L + el.LR * t)
        let peri = el.peri + el.periR * t
        let node = el.node + el.nodeR * t

        let omega = (peri - node) * deg2rad        // argument of perihelion
        let Omega = node * deg2rad

        // Mean anomaly, wrapped to [-180,180].
        var M = (L - peri).truncatingRemainder(dividingBy: 360.0)
        if M > 180 { M -= 360 }
        if M < -180 { M += 360 }
        let Mr = M * deg2rad

        // Solve Kepler's equation (Newton).
        var E = Mr + e * sin(Mr)
        for _ in 0..<12 {
            let dE = (E - e * sin(E) - Mr) / (1 - e * cos(E))
            E -= dE
            if abs(dE) < 1e-9 { break }
        }

        let xv = a * (cos(E) - e)
        let yv = a * sqrt(1 - e * e) * sin(E)

        let cosO = cos(Omega), sinO = sin(Omega)
        let cosw = cos(omega), sinw = sin(omega)
        let cosi = cos(inc), sini = sin(inc)

        let x = (cosw * cosO - sinw * sinO * cosi) * xv + (-sinw * cosO - cosw * sinO * cosi) * yv
        let y = (cosw * sinO + sinw * cosO * cosi) * xv + (-sinw * sinO + cosw * cosO * cosi) * yv
        let z = (sinw * sini) * xv + (cosw * sini) * yv
        return (x, y, z)
    }

    private static func eclipticRectToEquatorial(_ x: Double, _ y: Double, _ z: Double) -> (raHours: Double, decDeg: Double) {
        let eps = 23.43928 * deg2rad   // J2000 obliquity
        let xe = x
        let ye = cos(eps) * y - sin(eps) * z
        let ze = sin(eps) * y + cos(eps) * z
        var ra = atan2(ye, xe) * rad2deg
        if ra < 0 { ra += 360 }
        let dec = atan2(ze, sqrt(xe * xe + ye * ye)) * rad2deg
        return (ra / 15.0, dec)
    }

    /// Geocentric equatorial position of a planet.
    static func planetEquatorial(_ name: String, julianDay jd: Double) -> (raHours: Double, decDeg: Double) {
        let t = (jd - 2451545.0) / 36525.0
        let p = helioEcliptic(name, centuriesTT: t)
        let earth = helioEcliptic("Earth", centuriesTT: t)
        return eclipticRectToEquatorial(p.x - earth.x, p.y - earth.y, p.z - earth.z)
    }

    /// Geocentric equatorial position of the Sun (= negative of Earth's
    /// heliocentric vector).
    static func sunEquatorial(julianDay jd: Double) -> (raHours: Double, decDeg: Double) {
        let t = (jd - 2451545.0) / 36525.0
        let earth = helioEcliptic("Earth", centuriesTT: t)
        return eclipticRectToEquatorial(-earth.x, -earth.y, -earth.z)
    }

    // MARK: - Moon (Schlyter)

    /// Geocentric ecliptic longitude/latitude of the Moon, degrees.
    static func moonEcliptic(julianDay jd: Double) -> (lonDeg: Double, latDeg: Double) {
        let d = jd - 2451543.5   // Schlyter epoch: 2000-01-00 0:00 UT
        let rad = deg2rad

        let ws = 282.9404 + 4.70935e-5 * d
        let Ms = norm360(356.0470 + 0.9856002585 * d)

        let N = 125.1228 - 0.0529538083 * d
        let inc = 5.1454
        let w = 318.0634 + 0.1643573223 * d
        let a = 60.2666
        let e = 0.054900
        let M = norm360(115.3654 + 13.0649929509 * d)

        let Mr = M * rad
        var E = Mr + e * sin(Mr) * (1 + e * cos(Mr))
        for _ in 0..<8 {
            let dE = (E - e * sin(E) - Mr) / (1 - e * cos(E))
            E -= dE
            if abs(dE) < 1e-8 { break }
        }

        let xv = a * (cos(E) - e)
        let yv = a * sqrt(1 - e * e) * sin(E)
        let v = norm360(atan2(yv, xv) * rad2deg)
        let r = sqrt(xv * xv + yv * yv)

        let Nr = N * rad
        let ir = inc * rad
        let vw = (v + w) * rad

        let xh = r * (cos(Nr) * cos(vw) - sin(Nr) * sin(vw) * cos(ir))
        let yh = r * (sin(Nr) * cos(vw) + cos(Nr) * sin(vw) * cos(ir))
        let zh = r * (sin(vw) * sin(ir))

        var lon = atan2(yh, xh) * rad2deg
        var lat = atan2(zh, sqrt(xh * xh + yh * yh)) * rad2deg

        // Perturbations (Schlyter).
        let Ls = norm360(ws + Ms)
        let Lm = norm360(N + w + M)
        let Mm = M
        let Dm = norm360(Lm - Ls)
        let F = norm360(Lm - N)

        lon += -1.274 * sin((Mm - 2 * Dm) * rad)
        lon += 0.658 * sin(2 * Dm * rad)
        lon += -0.186 * sin(Ms * rad)
        lon += -0.059 * sin((2 * Mm - 2 * Dm) * rad)
        lon += -0.057 * sin((Mm - 2 * Dm + Ms) * rad)
        lon += 0.053 * sin((Mm + 2 * Dm) * rad)
        lon += 0.046 * sin((2 * Dm - Ms) * rad)
        lon += 0.041 * sin((Mm - Ms) * rad)
        lon += -0.035 * sin(Dm * rad)
        lon += -0.031 * sin((Mm + Ms) * rad)
        lon += -0.015 * sin((2 * F - 2 * Dm) * rad)
        lon += 0.011 * sin((Mm - 4 * Dm) * rad)

        lat += -0.173 * sin((F - 2 * Dm) * rad)
        lat += -0.055 * sin((Mm - F - 2 * Dm) * rad)
        lat += -0.046 * sin((Mm + F - 2 * Dm) * rad)
        lat += 0.033 * sin((F + 2 * Dm) * rad)
        lat += 0.017 * sin((2 * Mm + F) * rad)

        return (norm360(lon), lat)
    }

    static func moonEquatorial(julianDay jd: Double) -> (raHours: Double, decDeg: Double) {
        let d = jd - 2451543.5
        let m = moonEcliptic(julianDay: jd)
        let lonR = m.lonDeg * deg2rad
        let latR = m.latDeg * deg2rad
        let xh = cos(lonR) * cos(latR)
        let yh = sin(lonR) * cos(latR)
        let zh = sin(latR)

        let ecl = (23.4393 - 3.563e-7 * d) * deg2rad   // obliquity of date
        let xe = xh
        let ye = yh * cos(ecl) - zh * sin(ecl)
        let ze = yh * sin(ecl) + zh * cos(ecl)

        var ra = atan2(ye, xe) * rad2deg
        if ra < 0 { ra += 360 }
        let dec = atan2(ze, sqrt(xe * xe + ye * ye)) * rad2deg
        return (ra / 15.0, dec)
    }

    // MARK: - Phase & ecliptic helpers

    /// Geocentric ecliptic longitude of the Sun, degrees [0,360).
    static func sunEclipticLongitudeDeg(julianDay jd: Double) -> Double {
        let t = (jd - 2451545.0) / 36525.0
        let e = helioEcliptic("Earth", centuriesTT: t)
        var l = atan2(-e.y, -e.x) * rad2deg      // Sun = -Earth heliocentric
        if l < 0 { l += 360 }
        return l
    }

    /// Illuminated fraction (0 = new, 1 = full) and whether the Moon is waxing.
    static func moonPhase(julianDay jd: Double) -> (illumination: Double, waxing: Bool) {
        let ls = sunEclipticLongitudeDeg(julianDay: jd)
        let lm = moonEcliptic(julianDay: jd).lonDeg
        var elong = (lm - ls).truncatingRemainder(dividingBy: 360)
        if elong < 0 { elong += 360 }
        let k = (1 - cos(elong * deg2rad)) / 2
        return (k, elong < 180)   // Moon 0–180° east of the Sun = waxing
    }

    /// Ecliptic spherical (lon/lat, degrees) to geocentric equatorial.
    static func eclipticToEquatorial(lonDeg: Double, latDeg: Double) -> (raHours: Double, decDeg: Double) {
        let l = lonDeg * deg2rad
        let b = latDeg * deg2rad
        return eclipticRectToEquatorial(cos(b) * cos(l), cos(b) * sin(l), sin(b))
    }
}
