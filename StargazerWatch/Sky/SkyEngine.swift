import Foundation
import Combine

struct SkyMatch {
    let object: SkyObject
    let separation: Double   // degrees between watch pointing and the object
    /// Screen-space bearing to nudge toward the object, radians, 0 = up.
    let arrowAngle: Double
}

@MainActor
final class SkyEngine: ObservableObject {

    @Published var match: SkyMatch?
    @Published var scene: SkyScene?

    private var lastPlanetRefresh: Date = .distantPast
    private var cachedBodies: [SkyObject] = []

    // Brightness weighting: a bright planet a few degrees away should beat a
    // dim star slightly closer. score = separation + magnitude * 0.5
    // (lower magnitude = brighter = lower score = preferred).
    private let magnitudeWeight = 0.5

    /// Call on every motion tick.
    func update(pointing: PointingDirection,
                latitude: Double,
                longitude: Double,
                date: Date = Date()) {

        // Planets/Sun/Moon move slowly — refresh every 2 s, not every frame.
        if date.timeIntervalSince(lastPlanetRefresh) > 2.0 {
            cachedBodies = PlanetProvider.bodies(at: date)
            scene = SkyScene.compute(date: date, latitude: latitude, longitude: longitude)
            lastPlanetRefresh = date
        }

        var best: SkyObject?
        var bestScore = Double.greatestFiniteMagnitude
        var bestSep = 0.0

        func consider(_ obj: SkyObject, raHours: Double, decDeg: Double) {
            let h = CoordinateConverter.equatorialToHorizontal(
                raHours: raHours, decDegrees: decDeg,
                latitudeDeg: latitude, longitudeEastDeg: longitude, date: date)
            if h.altitude < -2 { return }   // below the horizon, skip

            let sep = CoordinateConverter.angularSeparation(
                alt1: pointing.altitude, az1: pointing.azimuth,
                alt2: h.altitude, az2: h.azimuth)
            let score = sep + obj.magnitude * magnitudeWeight
            if score < bestScore {
                bestScore = score
                bestSep = sep
                var resolved = obj
                resolved.altitude = h.altitude
                resolved.azimuth = h.azimuth
                best = resolved
            }
        }

        for body in cachedBodies {
            consider(body, raHours: body.raHours, decDeg: body.decDegrees)
        }
        for star in StarCatalog.stars {
            consider(star, raHours: star.raHours, decDeg: star.decDegrees)
        }

        guard let object = best else {
            match = nil
            return
        }

        let arrow = Self.arrowAngle(from: pointing, to: object)
        match = SkyMatch(object: object, separation: bestSep, arrowAngle: arrow)
    }

    /// Bearing from current pointing to the target, as an on-screen rotation
    /// where 0 = "tilt up", π/2 = "swing right", measured clockwise.
    private static func arrowAngle(from pointing: PointingDirection,
                                   to target: SkyObject) -> Double {
        var dAz = target.azimuth - pointing.azimuth
        while dAz > 180 { dAz -= 360 }
        while dAz < -180 { dAz += 360 }
        let dAlt = target.altitude - pointing.altitude
        // Screen: up = increase altitude, right = increase azimuth.
        return atan2(dAz, dAlt)
    }
}
