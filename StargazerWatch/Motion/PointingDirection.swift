import Foundation
import CoreMotion

struct PointingDirection {
    var azimuth: Double   // degrees from (magnetic) north, clockwise
    var altitude: Double  // degrees above horizon
}

enum PointingMath {

    // CALIBRATION KNOBS — verified on real hardware.
    //
    // The watch's body axes: +X right, +Y toward the top, +Z out of the
    // screen. The aim direction is the screen's outward normal (+Z).
    //
    // Reference frame .xMagneticNorthZVertical world axes:
    //   X = magnetic north, Z = up, Y = Z × X = west.
    // azimuth (from north, clockwise/eastward) = atan2(-worldY, worldX).
    //
    // On-device testing showed both axes reading reversed: altitude inverted
    // (tilt up → below horizon) and azimuth 180° off (N↔S, E↔W). Negating
    // altitude and adding 180° to azimuth together is equivalent to the aim
    // axis being the watch's back (−Z) instead of the screen — a consistent
    // antipodal correction.
    static let faceNormal = (x: 0.0, y: 0.0, z: 1.0)
    static let invertAltitude = true
    static let flipAzimuth = true

    /// Transform the watch's face normal into the world frame and read off
    /// azimuth/altitude. `attitude.rotationMatrix` maps world→body, so the
    /// body→world transform is its transpose; applying that to a body unit
    /// vector picks out the corresponding row of the matrix.
    static func direction(from motion: CMDeviceMotion) -> PointingDirection {
        let m = motion.attitude.rotationMatrix
        let n = faceNormal

        // world = Rᵀ · n   (R is world→body)
        let wx = m.m11 * n.x + m.m21 * n.y + m.m31 * n.z
        let wy = m.m12 * n.x + m.m22 * n.y + m.m32 * n.z
        let wz = m.m13 * n.x + m.m23 * n.y + m.m33 * n.z

        let len = max(1e-9, sqrt(wx * wx + wy * wy + wz * wz))
        var altitude = asin(max(-1, min(1, wz / len))) * Astronomy.rad2deg
        if invertAltitude { altitude = -altitude }

        var azimuth = atan2(-wy, wx) * Astronomy.rad2deg
        if flipAzimuth { azimuth += 180 }
        azimuth = azimuth.truncatingRemainder(dividingBy: 360)
        if azimuth < 0 { azimuth += 360 }

        return PointingDirection(azimuth: azimuth, altitude: altitude)
    }
}
