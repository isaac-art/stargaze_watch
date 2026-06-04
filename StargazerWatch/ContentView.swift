import SwiftUI

struct ContentView: View {
    @StateObject private var attitude = AttitudeTracker()
    @StateObject private var location = LocationProvider()
    @StateObject private var engine = SkyEngine()
    @State private var mode: SkyDisplayMode = .sky

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            content
            VStack {
                HStack {
                    confidenceDot
                    Spacer()
                    Text(mode.label)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.gray)
                }
                Spacer()
            }
            .padding(8)
        }
        .onAppear {
            attitude.start()
            location.start()
        }
        .onDisappear { attitude.stop() }
        .onReceive(attitude.$pointing) { p in
            guard let lat = location.latitude, let lon = location.longitude else { return }
            engine.update(pointing: p, latitude: lat, longitude: lon)
        }
    }

    @ViewBuilder
    private var content: some View {
        if !location.authorized {
            message("Allow location", system: "location.slash",
                    detail: "Needed to know which sky is above you.")
        } else if location.latitude == nil {
            message("Finding your sky…", system: "location",
                    detail: "First GPS fix outdoors can take ~30 s.")
        } else if !attitude.isRunning {
            message("No motion sensors", system: "exclamationmark.triangle",
                    detail: "Run on a real Apple Watch — the simulator has no magnetometer.")
        } else if let scene = engine.scene {
            ZStack {
                SkyView(pointing: attitude.pointing, scene: scene, mode: mode)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { mode = mode.next }
                if let m = engine.match {
                    bottomHUD(m)
                }
            }
        } else {
            message("Scanning the sky…", system: "sparkles", detail: nil)
        }
    }

    private func bottomHUD(_ m: SkyMatch) -> some View {
        VStack {
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "location.north.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.yellow)
                    .rotationEffect(.radians(m.arrowAngle))
                VStack(alignment: .leading, spacing: 0) {
                    Text(m.object.name)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(String(format: "%@ · %.0f° away", label(for: m.object.kind), m.separation))
                        .font(.system(size: 9))
                        .foregroundStyle(.gray)
                }
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.black.opacity(0.45), in: Capsule())
            .padding(.horizontal, 6)
            .padding(.bottom, 4)
        }
    }

    private func label(for kind: SkyObjectKind) -> String {
        switch kind {
        case .star: return "star"
        case .planet: return "planet"
        case .sun: return "Sun"
        case .moon: return "Moon"
        }
    }

    private func message(_ title: String, system: String, detail: String?) -> some View {
        VStack(spacing: 6) {
            Image(systemName: system)
                .font(.title3)
                .foregroundStyle(.yellow)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
            if let detail {
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 10)
    }

    private var confidenceDot: some View {
        Circle()
            .fill(confidenceColor)
            .frame(width: 8, height: 8)
    }

    private var confidenceColor: Color {
        switch attitude.confidence {
        case .high: return .green
        case .medium: return .yellow
        case .low: return .orange
        case .unavailable: return .red
        }
    }
}

#Preview {
    ContentView()
}
