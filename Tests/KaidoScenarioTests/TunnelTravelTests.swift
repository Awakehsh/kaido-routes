import Foundation
@testable import KaidoAppleAdapters
@testable import KaidoNavigation
import Testing

@Suite("Tunnel travel")
struct TunnelTravelTests {
  private let straight = TunnelCourse(bearings: [(0, 0)])

  @Test func brakingAndRestart() {
    var t = TunnelTravel(distance: 100, limit: 2_000, speed: 10, accuracy: 1, at: 0)
    for n in 1...50 {
      t.consume(.motion(acceleration: -2, yawRate: 0, verticalSpeed: nil), at: n * 100, course: straight)
    }
    #expect(t.speed == 0)
    #expect(abs(t.distance - 125) < 1)
    let parked = t.distance
    for n in 51...550 {
      t.consume(.motion(acceleration: 0.03, yawRate: 0, verticalSpeed: 1), at: n * 100, course: straight)
    }
    #expect(t.distance == parked)
    for n in 551...570 {
      t.consume(.motion(acceleration: 2, yawRate: 0, verticalSpeed: 0), at: n * 100, course: straight)
    }
    #expect(!t.held && t.distance > parked + 3)
    #expect(t.corrections == 0)
  }

  @Test func longSpeedAssistanceNeverCrossesTheNextDecision() throws {
    for source in [TunnelTravel.Reading.obd(speed: 18), .accessory(speed: 18, accuracy: 1)] {
      var t = TunnelTravel(distance: 10, limit: 3_650, speed: 18, accuracy: 1, at: 0)
      for second in 1...200 { t.consume(source, at: second * 1_000, course: straight) }
      let sample = t.estimate(at: 200_000)
      let before = try #require(sample)
      #expect(before.routeDistanceMeters == 3_610 && !before.isAtLimit)
      for second in 201...220 { t.consume(source, at: second * 1_000, course: straight) }
      #expect(t.distance == 3_650 && t.held)
    }
  }

  @Test func staleDroppedOrImpossibleSpeedCannotPullMarkerForward() {
    var t = TunnelTravel(distance: 0, limit: 2_000, speed: 10, accuracy: 1, at: 0)
    t.consume(.accessory(speed: 10, accuracy: 12), at: 300, course: straight)
    t.consume(.obd(speed: 49), at: 400, course: straight)
    #expect(t.source == nil)
    t.consume(.obd(speed: 10), at: 500, course: straight)
    t.consume(.obd(speed: 15), at: 400, course: straight)
    t.consume(.accessory(speed: 13, accuracy: 1), at: 900, course: straight)
    #expect(t.source == .obd && t.speed == 10 && t.distance == 5)
    #expect(t.estimate(at: 2_501)?.isAtLimit == true)
    t.consume(.obd(speed: 10), at: 2_800, course: straight)
    #expect(t.distance == 5)
  }

  @Test func anchoredBendCorrectionRejectsAmbiguityAndOtherOccurrences() {
    let yaw = [0.0, 0.01, 0.13, 0.46, 0.54, 0.58, 0.6]
    let samples = yaw.enumerated().map { (100 + Double($0.offset) * 20, $0.element) }
    let shape = samples.map { ($0.0 + 20, $0.1) }
    let course = TunnelCourse(bearings: shape)
    #expect(course.correction(samples: samples, anchor: 0, limit: 300) == 20)
    #expect(course.correction(samples: samples, anchor: 0, limit: 225) == nil)
    #expect(straight.correction(samples: samples, anchor: 0, limit: 300) == nil)
    let uniform = TunnelCourse(bearings: (0..<20).map { (Double($0 * 20), Double($0) * 0.1) })
    #expect(uniform.correction(samples: samples, anchor: 0, limit: 300) == nil)
  }

  @Test func mountedAxesFollowGravityAndDisarmOnMovement() throws {
    var mount = PhoneMount()
    for n in 1...22 {
      _ = mount.reading(gravity: [0, -1, 0], acceleration: .zero, rotation: .zero,
        at: Double(n) / 10, verticalSpeed: nil)
    }
    let reading = mount.reading(gravity: [0, -1, 0], acceleration: [0,0,-0.1],
      rotation: [0,-0.1,0], at: 2.3, verticalSpeed: 0.5)
    let result = try #require(reading)
    guard case .motion(let accel, let yaw, let climb) = result else { Issue.record("missing motion"); return }
    #expect(abs(accel - 0.981) < 0.01 && yaw == 0.1 && climb == 0.5)
    #expect(mount.reading(gravity: [1, 0, 0], acceleration: .zero, rotation: .zero,
      at: 2.4, verticalSpeed: nil) == nil)
    #expect(mount.reading(gravity: [0, 0, -1], acceleration: .zero, rotation: .zero,
      at: 2.5, verticalSpeed: nil) == nil)
  }

  @Test func onlyStandardSpeedResponsesAreAccepted() {
    var parser = OBDSpeedReader()
    #expect(OBDSpeedReader.request == Data("010D\r".utf8))
    #expect(parser.receive(Data("010D\rSEARCHING...\r41 0D ".utf8)) == .incomplete)
    #expect(parser.receive(Data("48\r>".utf8)) == .speed(20))
    #expect(parser.receive(Data("410d00\r>".utf8)) == .speed(0))
    for text in ["NO DATA\r>", "410C48>", "410DFF>", "410D40\r410D41>", "410D48>>", "410D+1>"] {
      #expect(parser.receive(Data(text.utf8)) == .invalid)
    }
    #expect(parser.receive(Data(repeating: 65, count: 257)) == .invalid)
  }
}
