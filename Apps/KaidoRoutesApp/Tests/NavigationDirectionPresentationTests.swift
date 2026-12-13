import KaidoNavigation
import XCTest

@testable import KaidoRoutesApp

final class NavigationDirectionPresentationTests: XCTestCase {
  @MainActor
  func testUnitTestHostUsesSilentNavigationOutput() {
    XCTAssertTrue(AppGuidanceSpeechOutputFactory.isSilent)
  }

  func testProviderTurnTextSelectsTheSameDirectionInSupportedLanguages() {
    let cases: [(String, SurfaceManeuver)] = [
      ("稍向左转，朝 Hatchobori 方向进入", .slightLeft),
      ("左折して八重洲通りに入る", .left),
      ("Turn right onto Left Street", .right),
      ("Keep left at the fork", .keepLeft),
      ("在港区芝公園三丁目，朝Daiichi Keihin方向右转进入日比谷通り", .right),
      ("在某地，朝目的地方向稍向左转进入街道", .slightLeft),
      ("在某地，朝右转公园方向进入左转街道", .unknown),
      ("右方向へ進む", .slightRight),
      ("右轉進入八重洲通", .right),
      ("Continue straight", .straight),
      ("Uターンしてください", .uTurn),
      ("Turn left, then turn right", .left),
      ("Continue onto Left Street", .unknown),
      ("Arrive on the right", .unknown),
      ("Turn leftwood avenue", .unknown),
      ("", .unknown),
    ]
    for (text, maneuver) in cases {
      XCTAssertEqual(SurfaceManeuver.from(instruction: text), maneuver, text)
    }
  }

  func testRouteArrowsFollowTheOrderedLoopAcrossSparseAndRepeatedVertices() throws {
    let frame = CGRect(x: 0, y: 0, width: 300, height: 300)
    let origin = CGPoint(x: 50, y: 50)
    let loop = [origin, CGPoint(x: 250, y: 50), CGPoint(x: 250, y: 250),
      CGPoint(x: 50, y: 250), origin]
    let clockwise = RouteDirectionArrow.layout(along: loop, in: frame, avoiding: [])
    let opposite = RouteDirectionArrow.layout(along: loop.reversed(), in: frame, avoiding: [])
    let repeated = RouteDirectionArrow.layout(along: loop + loop, in: frame, avoiding: [])
    XCTAssertEqual(try XCTUnwrap(clockwise.first).center, CGPoint(x: 88, y: 50))
    XCTAssertEqual(try XCTUnwrap(clockwise.first).angle, 0)
    XCTAssertEqual(try XCTUnwrap(opposite.first).center, CGPoint(x: 50, y: 88))
    XCTAssertEqual(try XCTUnwrap(opposite.first).angle, .pi / 2, accuracy: 0.001)
    XCTAssertTrue(clockwise.contains { $0.angle < 0 })
    XCTAssertEqual(repeated.map(\.center), clockwise.map(\.center))
  }

  func testArrowsLeaveRoomForTheVehicleAndSearchPastLabelsOnTheSameRoad() throws {
    let frame = CGRect(x: 0, y: 0, width: 320, height: 120)
    let start = CGPoint(x: 40, y: 60)
    let label = CGRect(x: 68, y: 50, width: 30, height: 20)
    let points = [start, start, CGPoint(x: 140, y: 60), CGPoint(x: 480, y: 60)]
    let arrows = RouteDirectionArrow.layout(along: points, in: frame, avoiding: [label])
    let first = try XCTUnwrap(arrows.first)
    XCTAssertGreaterThanOrEqual(first.center.x, label.maxX + 10)
    XCTAssertLessThan(first.center.x, 140)
    XCTAssertTrue(arrows.allSatisfy { frame.contains($0.center) })
    XCTAssertTrue(RouteDirectionArrow.layout(
      along: [start, CGPoint(x: 65, y: 60)], in: frame, avoiding: []).isEmpty)
  }

  func testLoopLabelsMatchTheSignAndDirectionOfTravel() {
    XCTAssertEqual(RoadDirection.inner.loopSymbol, "arrow.counterclockwise")
    XCTAssertEqual(RoadDirection.outer.loopSymbol, "arrow.clockwise")
    XCTAssertEqual(RoadDirection.inner.title(.init(locale: .simplifiedChinese)), "内环")
    XCTAssertEqual(RoadDirection.outer.title(.init(locale: .japanese)), "外回り")
    XCTAssertEqual(RoadDirection.east.title(.init(locale: .english)), "East")
    XCTAssertNil(RoadDirection.east.loopSymbol)
  }

  func testFollowingAnyCardinalDirectionKeepsTheVehiclePointingForward() {
    for bearing in [0.0, 90, 180, 270] {
      for pitch in [0.0, 45, 60] {
        XCTAssertEqual(
          NavigationDirectionPresentation.screenAngle(
            bearing: bearing, cameraHeading: bearing, cameraPitch: pitch
          ), 0, accuracy: 0.001
        )
      }
    }
  }

  func testBrowsingRotationAndNorthCrossingPreserveTheVehicleDirection() {
    XCTAssertEqual(
      NavigationDirectionPresentation.screenAngle(
        bearing: 90, cameraHeading: 0, cameraPitch: 0
      ), 90, accuracy: 0.001
    )
    XCTAssertEqual(
      NavigationDirectionPresentation.screenAngle(
        bearing: 0, cameraHeading: 90, cameraPitch: 45
      ), -90, accuracy: 0.001
    )
    XCTAssertEqual(
      NavigationDirectionPresentation.screenAngle(
        bearing: 1, cameraHeading: 359, cameraPitch: 0
      ), 2, accuracy: 0.001
    )
    XCTAssertEqual(
      NavigationDirectionPresentation.screenAngle(
        bearing: 359, cameraHeading: 1, cameraPitch: 0
      ), -2, accuracy: 0.001
    )
  }

  func testStationaryUncertainAndStaleFixesDoNotClaimVehicleDirection() {
    func course(speed: Double = 10, accuracy: Double? = 5, age: Int = 0) -> Double? {
      NavigationDirectionPresentation.vehicleCourse(
        from: RouteMatcherObservation(
          observedAtMilliseconds: 1_000,
          receivedAtMilliseconds: 1_000 + age,
          coordinate: MatcherCoordinate(latitude: 35.68, longitude: 139.76),
          horizontalAccuracyMeters: 5,
          courseDegrees: 270,
          courseAccuracyDegrees: accuracy,
          speedMetersPerSecond: speed,
          source: .phone
        )
      )
    }
    XCTAssertEqual(course(), 270)
    XCTAssertNil(course(speed: 0))
    XCTAssertNil(course(speed: 1))
    XCTAssertNil(course(accuracy: nil))
    XCTAssertNil(course(accuracy: 60))
    XCTAssertNil(course(age: 10_000))
    XCTAssertNil(course(age: -1))
  }
}
