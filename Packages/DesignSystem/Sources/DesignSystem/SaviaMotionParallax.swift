import Foundation
import Observation

#if os(iOS)
import CoreMotion
#endif

/// Paralaje suave basado en giroscopio (`CoreMotion`) para dar profundidad 2.5D
/// al paisaje japonés en iPhone físico. En Simulador, macOS o `UITEST_MODE` permanece quieto.
@MainActor
@Observable
public final class SaviaMotionParallax {
    public private(set) var offsetX: Double = 0
    public private(set) var offsetY: Double = 0

    #if os(iOS)
    private let manager = CMMotionManager()
    #endif
    private var isRunning = false

    public init() {}

    public func start(enabled: Bool) {
        guard enabled, !isRunning else { return }
        if ProcessInfo.processInfo.arguments.contains("UITEST_MODE") { return }

        #if os(iOS)
        guard manager.isDeviceMotionAvailable else { return }
        isRunning = true
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let attitude = motion?.attitude else { return }
            let clampedX = max(-1.0, min(1.0, attitude.roll / 0.45))
            let clampedY = max(-1.0, min(1.0, (attitude.pitch - 0.55) / 0.45))
            // Suavizado pasa-bajos con zona muerta para no disparar renders innecesarios en reposo
            let nextX = self.offsetX + (clampedX - self.offsetX) * 0.14
            let nextY = self.offsetY + (clampedY - self.offsetY) * 0.14
            if abs(nextX - self.offsetX) > 0.002 {
                self.offsetX = nextX
            }
            if abs(nextY - self.offsetY) > 0.002 {
                self.offsetY = nextY
            }
        }
        #endif
    }

    public func stop() {
        guard isRunning else { return }
        isRunning = false
        #if os(iOS)
        manager.stopDeviceMotionUpdates()
        #endif
        offsetX = 0
        offsetY = 0
    }
}
