import CoreMotion
import SwiftUI

/// How the phone is held, as two small numbers from -1 to 1. The backdrops
/// lean with it, so the screen feels like a window and not a picture.
@MainActor
final class Tilt: ObservableObject {
    static let shared = Tilt()

    @Published var x: Double = 0
    @Published var y: Double = 0

    private let manager = CMMotionManager()
    private var users = 0

    func begin() {
        users += 1
        guard users == 1, manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let gravity = motion?.gravity else { return }
            // Smoothed, so a shaky hand does not make the screen jitter.
            self.x += (max(-1, min(1, gravity.x * 1.6)) - self.x) * 0.12
            self.y += (max(-1, min(1, (gravity.y + 0.6) * 1.6)) - self.y) * 0.12
        }
    }

    func end() {
        users = max(0, users - 1)
        if users == 0 { manager.stopDeviceMotionUpdates() }
    }
}
