import XCTest

@MainActor
final class RouteExperienceUITests: XCTestCase {
  func testTunnelSettingsShowAutomaticSpeedWithoutStartingAScan() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-app.kaidoroutes.language.interface", "zh-Hans"]
    app.launchSilently()
    let elements = app.descendants(matching: .any)
    XCTAssertTrue(app.buttons["whole-shuto-settings"].waitForExistence(timeout: 8))
    app.buttons["whole-shuto-settings"].tap()
    let settings = elements["whole-shuto-tunnel-settings"]
    XCTAssertTrue(settings.waitForExistence(timeout: 5))
    settings.tap()
    XCTAssertTrue(elements["tunnel-motion"].waitForExistence(timeout: 5))
    XCTAssertTrue(elements["tunnel-accessory"].exists)
    XCTAssertTrue(elements["tunnel-automatic-obd"].exists)
    XCTAssertTrue(elements["tunnel-find-obd"].exists)
    XCTAssertFalse(elements["tunnel-obd-status"].exists)
    let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    shot.name = "Tunnel positioning options"
    shot.lifetime = .keepAlways
    add(shot)
  }

  func testPreviewFollowsPagingAndListWithoutChoosingAnEntrance() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-HATSUDAI-C1-PREVIEW",
      "-app.kaidoroutes.language.interface", "zh-Hans",
    ]
    app.launchSilently()
    let elements = app.descendants(matching: .any)
    let map = elements["whole-shuto-network-map"]
    func assertPreview(_ title: String) {
      let shown = XCTNSPredicateExpectation(
        predicate: NSPredicate(format: "value CONTAINS %@", title), object: map
      )
      XCTAssertEqual(XCTWaiter.wait(for: [shown], timeout: 10), .completed)
      XCTAssertFalse(elements["whole-shuto-start-circuit"].exists)
    }
    assertPreview("都心环状线 内环")
    elements["whole-shuto-circuit-option-shuto.circuit.c1-inner"].swipeLeft()
    assertPreview("都心环状线 外环")
    app.buttons["whole-shuto-all-routes"].tap()
    app.buttons["whole-shuto-list-shuto.circuit.c2-inner-bayshore"].tap()
    assertPreview("中央环状线 内环＋湾岸线")
    let choice = elements["whole-shuto-circuit-option-shuto.circuit.c2-inner-bayshore"]
    XCTAssertTrue(choice.isHittable)
    choice.tap()
    XCTAssertTrue(elements["whole-shuto-circuit-pairing"].waitForExistence(timeout: 15))
  }

  func testDayAndNightCatalogExposeRouteReferences() throws {
    for appearance in ["day", "night"] {
      let app = XCUIApplication()
      app.launchArguments = [
        "-app.kaidoroutes.language.interface", "en",
        "-app.kaidoroutes.map.appearance", appearance,
      ]
      app.launchSilently()
      let metrics = app.descendants(matching: .any)
        .matching(identifier: "whole-shuto-circuit-metrics-shuto.circuit.c1-inner").firstMatch
      XCTAssertTrue(metrics.waitForExistence(timeout: 15))
      XCTAssertTrue(metrics.label.contains("min"))
      XCTAssertTrue(app.staticTexts["Expressway only · estimate"].exists)
      let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
      screenshot.name = "Route catalog - \(appearance)"
      screenshot.lifetime = .keepAlways
      add(screenshot)
      app.terminate()
    }
  }
}
