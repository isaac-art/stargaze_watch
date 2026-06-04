import CoreGraphics
import Foundation

/// Maps a sky direction (az/alt) onto the watch screen, centred on wherever
/// the watch is currently pointing. A simple tangent-plane projection: good
/// near the centre, gently distorted at the edges — fine for a wrist HUD.
enum SkyProjection {

    /// Horizontal field of view across the full canvas width, degrees.
    static let fovDegrees = 70.0

    static func pixelsPerDegree(width: CGFloat) -> CGFloat {
        width / CGFloat(fovDegrees)
    }

    /// Returns nil when the target is behind the viewer (so curves don't
    /// streak across the screen when they wrap past ±180°).
    static func project(azimuth: Double,
                        altitude: Double,
                        centerAz: Double,
                        centerAlt: Double,
                        size: CGSize) -> CGPoint? {
        var dAz = azimuth - centerAz
        while dAz > 180 { dAz -= 360 }
        while dAz < -180 { dAz += 360 }
        if abs(dAz) > 100 { return nil }

        let dAlt = altitude - centerAlt
        let pxPerDeg = pixelsPerDegree(width: size.width)
        // Compress azimuth near the zenith, where degrees of azimuth subtend
        // a smaller angle on the sky.
        let cosAlt = cos(centerAlt * .pi / 180)
        let x = size.width / 2 + CGFloat(dAz) * cosAlt * pxPerDeg
        let y = size.height / 2 - CGFloat(dAlt) * pxPerDeg
        return CGPoint(x: x, y: y)
    }
}
