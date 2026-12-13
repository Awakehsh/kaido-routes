import Foundation
import KaidoNavigation

/// Only an accessory-produced, fresh velocity with its own accuracy can help
/// during a weak fix. A connected car audio route alone supplies no velocity.
extension CoreLocationObservationEnvelope {
  public var tunnelAccessorySpeed: TunnelTravel.Reading? {
    guard provenance.deliverySource == .externalAccessory,
      provenance.sourceInformationAvailable, !provenance.isSimulatedBySoftware,
      (0...1_500).contains(provenance.observationAgeMilliseconds),
      let speed = observation.speedMetersPerSecond,
      let accuracy = provenance.speedAccuracyMetersPerSecond,
      (0...50).contains(speed), (0...2).contains(accuracy)
    else { return nil }
    return .accessory(speed: speed, accuracy: accuracy)
  }
}

/// The display faces the cabin. Project its back normal onto the road plane
/// so portrait and landscape mounts use the same forward axis.
package struct PhoneMount {
  private var reference: SIMD3<Double>?
  private var stableSince = 0.0
  private var last = -1.0
  private var bias = 0.0
  private var samples = 0

  package init() {}

  package mutating func reading(
    gravity g: SIMD3<Double>, acceleration a: SIMD3<Double>, rotation r: SIMD3<Double>,
    at time: Double, verticalSpeed: Double?
  ) -> TunnelTravel.Reading? {
    let norm = sqrt((g * g).sum())
    guard time.isFinite, time > last, (0.95...1.05).contains(norm),
      abs(g.z) < 0.78, (r * r).sum() <= 1.44, (a * a).sum() < 1.1
    else {
      self = PhoneMount()
      return nil
    }
    let down = g / norm
    let yaw = (r * down).sum()
    let tilt = r - yaw * down
    if time - last > 0.5 || (tilt * tilt).sum() > 0.09
      || reference.map({ ($0 * down).sum() < 0.98 }) != false
    {
      reference = down
      stableSince = time
      bias = 0
      samples = 0
    }
    last = time
    let forward = (down * down.z - SIMD3<Double>(0, 0, 1)) / sqrt(1 - down.z * down.z)
    let along = (a * forward).sum() * 9.80665
    if time - stableSince < 2 {
      if abs(along) < 0.20 {
        samples += 1
        bias += (along - bias) / Double(samples)
      }
      return nil
    }
    return .motion(acceleration: along - bias, yawRate: yaw, verticalSpeed: verticalSpeed)
  }
}

#if os(iOS)
  import CoreMotion

  @MainActor
  public final class TunnelMotionSource {
    private let motion = CMMotionManager()
    private let altimeter = CMAltimeter()
    private var mount = PhoneMount()
    private var altitude: (meters: Double, time: Double)?
    private var climb: Double?
    private var generation = 0

    public init() {}
    public var available: Bool { motion.isDeviceMotionAvailable }
    public var supportsPressure: Bool { CMAltimeter.isRelativeAltitudeAvailable() }
    public var pressureAuthorized: Bool { CMAltimeter.authorizationStatus() == .authorized }

    /// Called only from the parked settings action.
    public func requestPressure(_ completion: @escaping @MainActor () -> Void) {
      guard supportsPressure else { return }
      altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] _, _ in
        MainActor.assumeIsolated {
          self?.altimeter.stopRelativeAltitudeUpdates()
          completion()
        }
      }
    }

    public func start(
      usePressure: Bool,
      deliver: @escaping @MainActor (TunnelTravel.Reading, Int) -> Void
    ) {
      stop()
      guard available else { return }
      let id = generation
      if usePressure && supportsPressure && pressureAuthorized {
        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
          MainActor.assumeIsolated {
            guard let self, id == self.generation, let data else { return }
            let height = data.relativeAltitude.doubleValue
            if let previous = self.altitude {
              let dt = data.timestamp - previous.time
              self.climb = (0.2...3).contains(dt) ? (height - previous.meters) / dt : nil
            }
            self.altitude = (height, data.timestamp)
          }
        }
      }
      motion.deviceMotionUpdateInterval = 0.1
      motion.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] data, _ in
        MainActor.assumeIsolated {
          guard let self, id == self.generation, let data else { return }
          let age = ProcessInfo.processInfo.systemUptime - data.timestamp
          guard (0...0.5).contains(age) else { return }
          let g = data.gravity, a = data.userAcceleration, r = data.rotationRate
          let vertical = self.altitude.flatMap { data.timestamp - $0.time <= 3 ? self.climb : nil }
          if let reading = self.mount.reading(
            gravity: SIMD3(g.x, g.y, g.z), acceleration: SIMD3(a.x, a.y, a.z),
            rotation: SIMD3(r.x, r.y, r.z), at: data.timestamp, verticalSpeed: vertical)
          {
            deliver(reading, Int((Date().timeIntervalSince1970 - age) * 1_000))
          }
        }
      }
    }

    public func stop() {
      generation += 1
      motion.stopDeviceMotionUpdates()
      altimeter.stopRelativeAltitudeUpdates()
      mount = PhoneMount()
      altitude = nil
      climb = nil
    }
  }
#endif
