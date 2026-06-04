import Foundation

enum CoordinateConverter {

    /// Convert equatorial (RA hours, Dec degrees) to local horizontal
    /// (altitude, azimuth) for an observer at the given location and time.
    /// Azimuth is degrees from north, clockwise (N=0, E=90, S=180, W=270).
    ///
    /// Catalog stars are J2000; precession over ~25 years is < 0.4°, well
    /// inside the magnetometer error budget, so it is intentionally ignored.
    static func equatorialToHorizontal(raHours: Double,
                                       decDegrees: Double,
                                       latitudeDeg: Double,
                                       longitudeEastDeg: Double,
                                       date: Date) -> (altitude: Double, azimuth: Double) {
        let d2r = Astronomy.deg2rad
        let r2d = Astronomy.rad2deg

        let jd = Astronomy.julianDay(date)
        let lst = Astronomy.lmstDegrees(julianDay: jd, longitudeEastDeg: longitudeEastDeg)

        var haDeg = lst - raHours * 15.0
        haDeg = haDeg.truncatingRemainder(dividingBy: 360.0)
        if haDeg < 0 { haDeg += 360.0 }

        let ha = haDeg * d2r
        let dec = decDegrees * d2r
        let lat = latitudeDeg * d2r

        let sinAlt = sin(dec) * sin(lat) + cos(dec) * cos(lat) * cos(ha)
        let alt = asin(max(-1, min(1, sinAlt)))

        let cosA = (sin(dec) - sin(alt) * sin(lat)) / (cos(alt) * cos(lat))
        let A = acos(max(-1, min(1, cosA))) * r2d
        let az = sin(ha) > 0 ? 360.0 - A : A

        return (alt * r2d, az)
    }

    /// Great-circle angular separation between two horizontal directions, deg.
    static func angularSeparation(alt1: Double, az1: Double,
                                  alt2: Double, az2: Double) -> Double {
        let d2r = Astronomy.deg2rad
        let a1 = alt1 * d2r, a2 = alt2 * d2r
        let dAz = (az1 - az2) * d2r
        let c = sin(a1) * sin(a2) + cos(a1) * cos(a2) * cos(dAz)
        return acos(max(-1, min(1, c))) * Astronomy.rad2deg
    }
}
