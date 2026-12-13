import Foundation
import KaidoRouting

/// A display-only odometer. No observation produced here enters the matcher.
public struct TunnelTravel: Sendable {
  public enum Source: String, Sendable { case motion, accessory, obd }

  public enum Reading: Sendable {
    case motion(acceleration: Double, yawRate: Double, verticalSpeed: Double?)
    case accessory(speed: Double, accuracy: Double)
    case obd(speed: Double)
  }

  public private(set) var source: Source?
  public private(set) var distance: Double
  public private(set) var speed: Double
  public private(set) var uncertainty = 25.0
  public private(set) var held = false
  public private(set) var corrections = 0
  private let start: Int
  private let anchor: Double
  private let limit: Double
  private var time: Int
  private var lastWheelTime: Int?
  private var lastSpeedTime: Int
  private var lastMotionTime: Int?
  private var lastYaw = 0.0
  private var totalTurn = 0.0
  private var turns: [(distance: Double, yaw: Double)] = []
  private var lastCorrection: Double
  private var speedError: Double
  private var pendingCorrection = 0.0

  public init(distance: Double, limit: Double, speed: Double, accuracy: Double?, at milliseconds: Int) {
    self.distance = distance
    self.anchor = distance
    self.limit = limit
    self.speed = min(50, max(0, speed))
    self.speedError = max(0.5, accuracy ?? 2)
    self.time = milliseconds
    self.start = milliseconds
    self.lastSpeedTime = milliseconds
    self.lastCorrection = distance
  }

  /// Speeds are m/s, acceleration is m/s², positive yaw turns clockwise.
  /// Ignore out-of-order callbacks. A gap in an established feed ends the
  /// estimate until the next independently matched anchor.
  public mutating func consume(
    _ reading: Reading, at milliseconds: Int, course: TunnelCourse
  ) {
    guard !held, milliseconds >= time else { return }
    let dt = Double(milliseconds - time) / 1_000
    guard dt <= 2 else {
      if source != nil { held = true }
      return
    }
    let previousSpeed = speed
    var vertical = 0.0
    var useYaw = false
    switch reading {
    case .obd(let value):
      guard acceptsSpeed(value, at: milliseconds) else { return }
      lastWheelTime = milliseconds
      lastSpeedTime = milliseconds
      source = .obd
      speedError = 0.5
      speed = value
    case .accessory(let value, let accuracy):
      guard accuracy.isFinite, (0...2).contains(accuracy),
        lastWheelTime.map({ milliseconds - $0 > 1_500 }) ?? true,
        acceptsSpeed(value, at: milliseconds)
      else { return }
      lastSpeedTime = milliseconds
      source = .accessory
      speedError = max(0.5, accuracy)
      speed = value
    case .motion(let acceleration, let yaw, let verticalSpeed):
      guard acceleration.isFinite, abs(acceleration) <= 10,
        yaw.isFinite, abs(yaw) <= 1.2
      else { return }
      let sampleGap = Double(milliseconds - (lastMotionTime ?? start)) / 1_000
      if sampleGap <= 0.5 {
        totalTurn += (lastYaw + yaw) * 0.5 * sampleGap
      } else {
        turns.removeAll(keepingCapacity: true)
      }
      lastMotionTime = milliseconds
      lastYaw = yaw
      useYaw = true
      if let verticalSpeed, verticalSpeed.isFinite, abs(verticalSpeed) <= 5 {
        vertical = verticalSpeed
      }
      if source == nil || milliseconds - lastSpeedTime > 1_500 || source == .motion {
        source = .motion
        let forward = abs(acceleration) < 0.09 ? 0 : acceleration
        speed = min(50, max(0, speed + forward * dt))
        if speed < 0.6 && forward <= 0 { speed = 0 }
        speedError += 0.025 * dt
      }
    }
    time = milliseconds
    let mean = (previousSpeed + speed) * 0.5
    // Pressure transients must never turn into horizontal movement.
    let climb = min(abs(vertical), mean * 0.15)
    let advance = sqrt(max(0, mean * mean - climb * climb)) * dt
    let adjustment = min(advance * 0.3, max(-advance * 0.3, pendingCorrection))
    pendingCorrection -= adjustment
    distance = min(limit, distance + advance + adjustment)
    uncertainty += (source == .motion ? speedError * dt : 0.05 * dt + 0.025 * advance)
    if useYaw && speed >= 3 && distance < limit {
      correctBend(on: course)
    }
    if distance >= limit || uncertainty >= 180 || milliseconds - start >= 900_000 {
      held = true
    }
  }

  private func acceptsSpeed(_ value: Double, at milliseconds: Int) -> Bool {
    let seconds = Double(milliseconds - lastSpeedTime) / 1_000
    return value.isFinite && (0...50).contains(value)
      && abs(value - speed) <= 3 + 10 * min(2, seconds)
  }

  public mutating func estimate(at milliseconds: Int) -> TunnelPositionEstimate? {
    guard source != nil, milliseconds >= start else { return nil }
    if milliseconds - time > 2_000 { held = true }
    return TunnelPositionEstimate(
      routeDistanceMeters: distance, uncertaintyRadiusMeters: uncertainty,
      elapsedSeconds: Double(milliseconds - start) / 1_000, isAtLimit: held)
  }

  private mutating func correctBend(on course: TunnelCourse) {
    guard distance - (turns.last?.distance ?? anchor) >= 20 else { return }
    turns.append((distance, totalTurn))
    if turns.count > 7 { turns.removeFirst() }
    guard turns.count == 7, distance - lastCorrection >= 140,
      let offset = course.correction(samples: turns, anchor: anchor, limit: limit)
    else { return }
    // Spread the correction over forward travel, never move a stopped car.
    pendingCorrection = offset
    corrections += 1
    lastCorrection = distance
    turns.removeAll(keepingCapacity: true)
    uncertainty = max(25, uncertainty * 0.8)
  }
}

/// Cumulative distance preserves repeated passes of the same physical road.
/// Matching is confined to the current approach, never a nearby parallel road.
public struct TunnelCourse: Sendable {
  private let bearings: [(meters: Double, radians: Double)]

  public init(route: ShutoPlannedRoute) {
    var distance = 0.0
    var result: [(Double, Double)] = []
    for (i, edge) in route.edges.enumerated() {
      let a = route.coordinates[i], b = route.coordinates[i + 1]
      let east = (b.longitude - a.longitude) * cos(a.latitude * .pi / 180)
      result.append((distance + edge.lengthMeters / 2, atan2(east, b.latitude - a.latitude)))
      distance += edge.lengthMeters
    }
    bearings = result
  }

  package init(bearings: [(Double, Double)]) { self.bearings = bearings }

  private func bearing(at meters: Double) -> Double {
    var lo = 0
    var hi = bearings.count
    while hi - lo > 1 {
      let mid = (lo + hi) / 2
      if bearings[mid].meters <= meters { lo = mid } else { hi = mid }
    }
    let a = bearings[lo]
    guard hi < bearings.count, meters > a.meters else { return a.radians }
    let b = bearings[hi]
    let delta = b.radians - a.radians
    return a.radians + atan2(sin(delta), cos(delta)) * (meters - a.meters) / (b.meters - a.meters)
  }

  /// Compare six successive signed changes in heading. A straight road,
  /// constant-radius arc or repeated bend has no unique alignment.
  package func correction(samples: [(distance: Double, yaw: Double)], anchor: Double, limit: Double) -> Double? {
    guard !bearings.isEmpty, let first = samples.first, let last = samples.last,
      samples.count == 7, abs(last.yaw - first.yaw) > 0.35
    else { return nil }
    var scores: [(offset: Double, error: Double)] = []
    for offset in stride(from: -40.0, through: 40.0, by: 5.0) {
      guard first.distance + offset >= anchor, last.distance + offset < limit else { continue }
      var error = 0.0
      for (a, b) in zip(samples, samples.dropFirst()) {
        let residual = bearing(at: b.distance + offset) - bearing(at: a.distance + offset) - (b.yaw - a.yaw)
        error += abs(atan2(sin(residual), cos(residual)))
      }
      scores.append((offset, error))
    }
    guard let best = scores.min(by: { $0.error < $1.error }),
      best.error < 0.30, abs(best.offset) < 40,
      let uncorrected = scores.first(where: { $0.offset == 0 }),
      uncorrected.error > best.error + 0.15,
      scores.filter({ abs($0.offset - best.offset) >= 15 }).allSatisfy({ $0.error > best.error + 0.10 })
    else { return nil }
    return best.offset
  }
}
