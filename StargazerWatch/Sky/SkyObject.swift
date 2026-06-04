import Foundation

enum SkyObjectKind {
    case star
    case planet
    case sun
    case moon
}

struct SkyObject: Identifiable {
    let id: String
    let name: String
    let kind: SkyObjectKind
    let magnitude: Double

    // Fixed catalog coordinates (J2000) for stars. Planets/Sun/Moon
    // carry placeholder values here and are recomputed each tick.
    let raHours: Double
    let decDegrees: Double

    // Filled in by the engine for the current time + location.
    var altitude: Double = 0   // degrees, 0 = horizon, 90 = zenith
    var azimuth: Double = 0    // degrees from true... (magnetic) north, clockwise
}
