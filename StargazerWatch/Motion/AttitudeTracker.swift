import Foundation
import CoreMotion
import Combine

enum MagnetometerConfidence {
    case unavailable   // simulator or no calibration yet
    case low
    case medium
    case high

    init(_ accuracy: CMMagneticFieldCalibrationAccuracy) {
        switch accuracy {
        case .uncalibrated: self = .unavailable
        case .low: self = .low
        case .medium: self = .medium
        case .high: self = .high
        @unknown default: self = .low
        }
    }
}

@MainActor
final class AttitudeTracker: ObservableObject {

    @Published var pointing = PointingDirection(azimuth: 0, altitude: 0)
    @Published var confidence: MagnetometerConfidence = .unavailable
    @Published var isRunning = false

    private let manager = CMMotionManager()
    private let queue = OperationQueue()

    func start() {
        guard CMMotionManager().isDeviceMotionAvailable else {
            isRunning = false
            return
        }
        guard !manager.isDeviceMotionActive else { return }

        manager.deviceMotionUpdateInterval = 1.0 / 10.0   // 10 Hz; faster wastes battery
        manager.showsDeviceMovementDisplay = true
        isRunning = true

        manager.startDeviceMotionUpdates(
            using: .xMagneticNorthZVertical,
            to: queue
        ) { [weak self] motion, _ in
            guard let motion else { return }

            let dir = PointingMath.direction(from: motion)
            let conf = MagnetometerConfidence(motion.magneticField.accuracy)

            Task { @MainActor in
                guard let self else { return }
                self.confidence = conf
                self.pointing = dir
            }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        isRunning = false
    }
}
