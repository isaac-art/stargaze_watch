import SwiftUI

enum SkyDisplayMode: CaseIterable {
    case sky            // horizon + sun/moon/planets + ecliptic
    case stars          // sky + bright stars
    case constellations // sky + stars + constellation figures
    case minimal        // just horizon + reticle

    var next: SkyDisplayMode {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }

    var label: String {
        switch self {
        case .sky: return "Sky"
        case .stars: return "Stars"
        case .constellations: return "Constellations"
        case .minimal: return "Minimal"
        }
    }
}

struct SkyView: View {
    let pointing: PointingDirection
    let scene: SkyScene
    let mode: SkyDisplayMode

    var body: some View {
        Canvas { ctx, size in
            let cAz = pointing.azimuth
            let cAlt = pointing.altitude

            func p(_ az: Double, _ alt: Double) -> CGPoint? {
                SkyProjection.project(azimuth: az, altitude: alt,
                                      centerAz: cAz, centerAlt: cAlt, size: size)
            }
            let bounds = CGRect(origin: .zero, size: size).insetBy(dx: -40, dy: -40)

            drawHorizon(ctx, size, p)
            drawCardinals(ctx, size, p)

            if mode != .minimal {
                drawEcliptic(ctx, size, p, bounds)

                for planet in scene.planets {
                    if let pt = p(planet.azimuth, planet.altitude), bounds.contains(pt) {
                        drawPlanet(ctx, at: pt, name: planet.name)
                    }
                }
                drawSun(ctx, size, p, bounds)
                drawMoon(ctx, size, p, bounds)
            }

            if mode == .stars || mode == .constellations {
                drawStars(ctx, size, p, bounds)
            }
            if mode == .constellations {
                drawConstellations(ctx, size, p)
            }

            drawReticle(ctx, size)
        }
        .drawingGroup()
    }

    // MARK: Stars & constellations

    private func starRadius(_ mag: Double) -> CGFloat {
        // Brightest (~ -1) ≈ 3 px, faintest (~4) ≈ 0.6 px.
        max(0.6, min(3.2, CGFloat(2.6 - mag * 0.55)))
    }

    private func drawStars(_ ctx: GraphicsContext, _ size: CGSize,
                           _ p: (Double, Double) -> CGPoint?, _ bounds: CGRect) {
        for s in scene.stars {
            guard s.altitude > -3, let pt = p(s.azimuth, s.altitude),
                  bounds.contains(pt) else { continue }
            let r = starRadius(s.magnitude)
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r,
                                            width: 2 * r, height: 2 * r)),
                     with: .color(.white.opacity(0.9)))
        }
    }

    private func drawConstellations(_ ctx: GraphicsContext, _ size: CGSize,
                                    _ p: (Double, Double) -> CGPoint?) {
        // Resolve every catalog star to a screen point once.
        var pos: [String: CGPoint] = [:]
        for s in scene.stars where s.altitude > -3 {
            if let pt = p(s.azimuth, s.altitude) { pos[s.name] = pt }
        }
        for c in Constellations.all {
            var path = Path()
            var pts: [CGPoint] = []
            for (a, b) in c.segments {
                guard let pa = pos[a], let pb = pos[b] else { continue }
                if hypot(pa.x - pb.x, pa.y - pb.y) > size.width * 1.5 { continue }
                path.move(to: pa); path.addLine(to: pb)
                pts.append(pa); pts.append(pb)
            }
            guard pts.count >= 2 else { continue }
            ctx.stroke(path, with: .color(.cyan.opacity(0.45)), lineWidth: 1)
            let cx = pts.map(\.x).reduce(0, +) / CGFloat(pts.count)
            let cy = pts.map(\.y).reduce(0, +) / CGFloat(pts.count)
            ctx.draw(Text(c.name).font(.system(size: 8))
                .foregroundColor(.cyan.opacity(0.7)),
                     at: CGPoint(x: cx, y: cy))
        }
    }

    // MARK: Horizon & ground

    private func drawHorizon(_ ctx: GraphicsContext, _ size: CGSize,
                             _ p: (Double, Double) -> CGPoint?) {
        var path = Path()
        var started = false
        for d in stride(from: -90.0, through: 90.0, by: 3.0) {
            guard let pt = p(pointing.azimuth + d, 0) else { started = false; continue }
            if started { path.addLine(to: pt) } else { path.move(to: pt); started = true }
        }
        ctx.stroke(path, with: .color(.green.opacity(0.55)), lineWidth: 1.5)
    }

    private func drawCardinals(_ ctx: GraphicsContext, _ size: CGSize,
                               _ p: (Double, Double) -> CGPoint?) {
        let marks: [(Double, String)] = [(0, "N"), (90, "E"), (180, "S"), (270, "W")]
        for (az, label) in marks {
            guard let pt = p(az, 0) else { continue }
            guard pt.x >= 0, pt.x <= size.width else { continue }
            ctx.draw(Text(label).font(.system(size: 9, weight: .bold))
                .foregroundColor(.green.opacity(0.8)),
                     at: CGPoint(x: pt.x, y: pt.y + 10))
        }
    }

    // MARK: Ecliptic

    private func drawEcliptic(_ ctx: GraphicsContext, _ size: CGSize,
                              _ p: (Double, Double) -> CGPoint?, _ bounds: CGRect) {
        var path = Path()
        var prev: CGPoint?
        for sample in scene.ecliptic {
            guard let pt = p(sample.az, sample.alt) else { prev = nil; continue }
            if let last = prev, hypot(pt.x - last.x, pt.y - last.y) < size.width {
                path.move(to: last)
                path.addLine(to: pt)
            }
            prev = pt
        }
        ctx.stroke(path, with: .color(.orange.opacity(0.45)),
                   style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
    }

    // MARK: Bodies

    private func drawPlanet(_ ctx: GraphicsContext, at pt: CGPoint, name: String) {
        let r: CGFloat = 3
        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: 2 * r, height: 2 * r)),
                 with: .color(.orange))
        ctx.draw(Text(String(name.prefix(2))).font(.system(size: 9))
            .foregroundColor(.orange),
                 at: CGPoint(x: pt.x, y: pt.y - 11))
    }

    private func drawSun(_ ctx: GraphicsContext, _ size: CGSize,
                         _ p: (Double, Double) -> CGPoint?, _ bounds: CGRect) {
        guard let pt = p(scene.sun.azimuth, scene.sun.altitude) else { return }
        guard bounds.contains(pt) else {
            edgeMarker(ctx, size, target: pt, color: .yellow); return
        }
        if scene.sunIsUp {
            let r: CGFloat = 15
            let inner: CGFloat = r + 4
            let outer: CGFloat = r + 11
            for i in 0..<12 {
                let angle = Double(i) / 12.0 * 2.0 * Double.pi
                let cosA = CGFloat(cos(angle))
                let sinA = CGFloat(sin(angle))
                let p1 = CGPoint(x: pt.x + cosA * inner, y: pt.y + sinA * inner)
                let p2 = CGPoint(x: pt.x + cosA * outer, y: pt.y + sinA * outer)
                var ray = Path(); ray.move(to: p1); ray.addLine(to: p2)
                ctx.stroke(ray, with: .color(.yellow), lineWidth: 2)
            }
            let diameter: CGFloat = 2 * r
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r,
                                            width: diameter, height: diameter)),
                     with: .color(.yellow))
        } else {
            // Quiet night sun: small, dim, no rays.
            let r: CGFloat = 6
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: 2*r, height: 2*r)),
                     with: .color(.orange.opacity(0.35)))
        }
    }

    private func drawMoon(_ ctx: GraphicsContext, _ size: CGSize,
                          _ p: (Double, Double) -> CGPoint?, _ bounds: CGRect) {
        guard let pt = p(scene.moon.azimuth, scene.moon.altitude) else { return }
        guard bounds.contains(pt) else {
            edgeMarker(ctx, size, target: pt, color: .white); return
        }
        let r: CGFloat = 13
        // Dark disk.
        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: 2*r, height: 2*r)),
                 with: .color(.gray.opacity(0.28)))
        // Lit lune.
        let k = max(0, min(1, scene.moon.illumination))
        if k > 0.02 {
            ctx.fill(litLune(center: pt, r: r, k: k, waxing: scene.moon.waxing),
                     with: .color(Color(white: 0.96)))
        }
        ctx.stroke(Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: 2*r, height: 2*r)),
                   with: .color(.white.opacity(0.5)), lineWidth: 0.5)
    }

    /// Sunlit portion of the Moon. Terminator x at scanline height y is
    /// (1 − 2k)·X for a waxing moon (lit on the right limb); waning mirrors it.
    private func litLune(center c: CGPoint, r: CGFloat, k: Double, waxing: Bool) -> Path {
        let steps = 40
        let term = CGFloat(1 - 2 * k)
        var right: [CGPoint] = []   // bright limb
        var left: [CGPoint] = []    // terminator
        for i in 0...steps {
            let y = -r + 2 * r * CGFloat(i) / CGFloat(steps)
            let x = sqrt(max(0, r * r - y * y))
            let sign: CGFloat = waxing ? 1 : -1
            right.append(CGPoint(x: c.x + sign * x, y: c.y + y))
            left.append(CGPoint(x: c.x + sign * term * x, y: c.y + y))
        }
        var path = Path()
        path.move(to: right[0])
        for pt in right.dropFirst() { path.addLine(to: pt) }
        for pt in left.reversed() { path.addLine(to: pt) }
        path.closeSubpath()
        return path
    }

    /// Small chevron at the screen edge pointing toward an off-canvas body.
    private func edgeMarker(_ ctx: GraphicsContext, _ size: CGSize,
                            target: CGPoint, color: Color) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let v = CGVector(dx: target.x - center.x, dy: target.y - center.y)
        let len = max(1, hypot(v.dx, v.dy))
        let radius = min(size.width, size.height) / 2 - 8
        let pt = CGPoint(x: center.x + v.dx / len * radius,
                         y: center.y + v.dy / len * radius)
        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 3, y: pt.y - 3, width: 6, height: 6)),
                 with: .color(color.opacity(0.8)))
    }

    private func drawReticle(_ ctx: GraphicsContext, _ size: CGSize) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        var path = Path()
        path.move(to: CGPoint(x: c.x - 6, y: c.y)); path.addLine(to: CGPoint(x: c.x + 6, y: c.y))
        path.move(to: CGPoint(x: c.x, y: c.y - 6)); path.addLine(to: CGPoint(x: c.x, y: c.y + 6))
        ctx.stroke(path, with: .color(.white.opacity(0.35)), lineWidth: 1)
    }
}
