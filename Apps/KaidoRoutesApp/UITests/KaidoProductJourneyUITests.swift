import CoreLocation
import XCTest

@MainActor
final class KaidoProductJourneyUITests: XCTestCase {

  func testDaikokuRecommendationEndsAtPA() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-WHOLE-SHUTO-RECOMMENDED-LIVE-ROUTE-PREVIEW", "-app.kaidoroutes.language.interface", "en"]
    app.launchSilently()
    let circuit = previewCircuit("shuto.circuit.wangan-daikoku-run", in: app)
    circuit.tap()
    let use = element("whole-shuto-start-circuit", in: app)
    XCTAssertTrue(use.waitForExistence(timeout: 5))
    XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: use)], timeout: 20), .completed)
    let pairing = element("whole-shuto-circuit-pairing", in: app)
    XCTAssertTrue(pairing.label.contains("大黒PA"))
    XCTAssertFalse(pairing.label.contains("RECOMMENDED EXIT"))
    use.tap()
    let destination = element("whole-shuto-route-destination", in: app)
    XCTAssertTrue(destination.waitForExistence(timeout: 8))
    XCTAssertTrue(destination.label.contains("DESTINATION"))
    XCTAssertTrue(destination.label.contains("大黒PA"))
    XCTAssertFalse(element("whole-shuto-review-edit-parking-stops", in: app).exists)
    let start = element("whole-shuto-start-live-drive", in: app)
    XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: start)], timeout: 20), .completed)
    let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    image.name = "Daikoku PA destination"
    image.lifetime = .keepAlways
    add(image)
  }

  func testPAIsSelectedThroughDestinationSearch() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-WHOLE-SHUTO-SEARCH-PREVIEW", "-app.kaidoroutes.language.interface", "zh-Hans"]
    app.launchSilently()
    let circuit = element("whole-shuto-circuit-option-shuto.circuit.c1-inner", in: app)
    XCTAssertTrue(circuit.waitForExistence(timeout: 8))
    circuit.tap()
    let use = element("whole-shuto-start-circuit", in: app)
    XCTAssertTrue(use.waitForExistence(timeout: 5))
    XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: use)], timeout: 20), .completed)
    use.tap()
    let edit = element("whole-shuto-review-edit-ending", in: app)
    XCTAssertTrue(edit.waitForExistence(timeout: 8))
    edit.tap()
    element("whole-shuto-ending-destination", in: app).tap()
    let search = app.textFields["whole-shuto-ending-search"]
    XCTAssertTrue(search.waitForExistence(timeout: 5))
    search.tap()
    search.typeText("大黑")
    let pa = element("whole-shuto-ending-suggestion-shuto-pa:shuto.pa.daikoku", in: app)
    XCTAssertTrue(pa.waitForExistence(timeout: 5))
    pa.tap()
    element("whole-shuto-ending-apply", in: app).tap()
    let destination = element("whole-shuto-route-destination", in: app)
    XCTAssertTrue(destination.waitForExistence(timeout: 15))
    XCTAssertTrue(destination.label.contains("大黒PA"), destination.label)
    XCTAssertTrue(destination.label.contains("目的地"))
  }

  func testJourneyEndingCanBeChangedBeforeDeparture() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-ROUTE-PREVIEW",
      "-app.kaidoroutes.language.interface", "zh-Hans"
    ]
    app.launchSilently()
    let title = element("whole-shuto-route-summary-title", in: app)
    XCTAssertTrue(title.waitForExistence(timeout: 8))
    let routeTitle = title.label
    XCTAssertFalse(routeTitle.contains("全体路線図"))
    let edit = element("whole-shuto-edit-ending", in: app)
    XCTAssertTrue(edit.waitForExistence(timeout: 5))
    edit.tap()
    element("whole-shuto-ending-returnToOrigin", in: app).tap()
    element("whole-shuto-ending-apply", in: app).tap()
    XCTAssertTrue(edit.waitForExistence(timeout: 5))
    XCTAssertTrue(edit.label.contains("返回出发地"))
    XCTAssertEqual(title.label, routeTitle)
    edit.tap()
    element("whole-shuto-ending-destination", in: app).tap()
    let search = element("whole-shuto-ending-search", in: app)
    XCTAssertTrue(search.waitForExistence(timeout: 3))
    XCTAssertFalse(element("whole-shuto-ending-apply", in: app).isEnabled)
    app.buttons["取消"].tap()
    XCTAssertTrue(edit.label.contains("返回出发地"))
    edit.tap()
    element("whole-shuto-ending-exit", in: app).tap()
    XCTAssertTrue(element("whole-shuto-ending-exit-picker", in: app).exists)
    let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    screenshot.name = "Journey ending choices"
    screenshot.lifetime = .keepAlways
    add(screenshot)
    element("whole-shuto-ending-apply", in: app).tap()
    XCTAssertTrue(edit.waitForExistence(timeout: 5))
    XCTAssertTrue(edit.label.contains("在高速出口结束"))
    XCTAssertEqual(title.label, routeTitle)
  }

  func testSelectedCircuitContinuesToSearchedPlace() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-SEARCH-PREVIEW",
      "-app.kaidoroutes.language.interface", "zh-Hans"
    ]
    app.launchSilently()
    let circuit = element("whole-shuto-circuit-option-shuto.circuit.c1-inner", in: app)
    XCTAssertTrue(circuit.waitForExistence(timeout: 8))
    circuit.tap()
    let start = element("whole-shuto-start-circuit", in: app)
    XCTAssertTrue(start.waitForExistence(timeout: 5))
    XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "isEnabled == true"), object: start
    )], timeout: 15), .completed)
    start.tap()
    let close = element("whole-shuto-review-close", in: app)
    XCTAssertTrue(close.waitForExistence(timeout: 8))
    close.tap()
    let title = element("whole-shuto-route-summary-title", in: app).label
    XCTAssertTrue(title.contains("C1"))
    element("whole-shuto-edit-ending", in: app).tap()
    element("whole-shuto-ending-destination", in: app).tap()
    let field = element("whole-shuto-ending-search", in: app)
    field.tap()
    field.typeText("NoSuchPlace")
    XCTAssertFalse(element("whole-shuto-ending-apply", in: app).isEnabled)
    element("whole-shuto-ending-search-submit", in: app).tap()
    XCTAssertTrue(element("whole-shuto-ending-search-empty", in: app).waitForExistence(timeout: 5))
    field.tap()
    field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "NoSuchPlace".count))
    field.typeText("东京")
    element("whole-shuto-ending-search-submit", in: app).tap()
    XCTAssertFalse(element("whole-shuto-ending-apply", in: app).isEnabled)
    let suggestion = element("whole-shuto-ending-suggestion-preview.tokyo-tower", in: app)
    XCTAssertTrue(suggestion.waitForExistence(timeout: 5))
    suggestion.tap()
    XCTAssertTrue(element("whole-shuto-ending-selected-place", in: app).waitForExistence(timeout: 5))
    XCTAssertTrue(element("whole-shuto-ending-apply", in: app).isEnabled)
    let selection = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    selection.name = "Selected onward destination"
    selection.lifetime = .keepAlways
    add(selection)
    element("whole-shuto-ending-apply", in: app).tap()
    let review = element("whole-shuto-review-journey", in: app)
    XCTAssertTrue(review.waitForExistence(timeout: 5))
    XCTAssertEqual(element("whole-shuto-route-summary-title", in: app).label, title)
    review.tap()
    XCTAssertTrue(app.staticTexts["东京塔"].waitForExistence(timeout: 5))
    XCTAssertTrue(element("whole-shuto-start-simulation", in: app).isEnabled)
  }

  func testDefaultLaunchMakesWholeShutoMapTheProduct() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    XCTAssertTrue(
      element("whole-shuto-product", in: app)
        .waitForExistence(timeout: 5)
    )
    XCTAssertEqual(
      element("whole-shuto-product", in: app).value as? String,
      "PLANNING"
    )
    // Diagram-first home: the self-drawn network map is the default canvas
    // and the geographic map stays one toggle away.
    XCTAssertTrue(
      element("whole-shuto-network-map", in: app).exists
    )
    XCTAssertEqual(
      element("whole-shuto-network-map", in: app).label,
      "全网线路图"
    )
    XCTAssertFalse(
      element("whole-shuto-geographic-map", in: app).exists
    )
    element("whole-shuto-map-geographic", in: app).tap()
    XCTAssertTrue(
      element("whole-shuto-geographic-map", in: app)
        .waitForExistence(timeout: 3)
    )
    element("whole-shuto-map-network", in: app).tap()
    XCTAssertTrue(
      element("whole-shuto-network-map", in: app)
        .waitForExistence(timeout: 3)
    )
    XCTAssertEqual(element("whole-shuto-brand", in: app).label, "KAIDO")
    let networkMap = element("whole-shuto-network-map", in: app)
    // Collapsing the catalog returns to the complete, unhighlighted network.
    element("whole-shuto-planning-dock-handle", in: app).tap()
    let summary = element("whole-shuto-planning-dock-summary", in: app)
    XCTAssertTrue(summary.waitForExistence(timeout: 3))
    let browseValue = networkMap.value as? String ?? ""
    XCTAssertFalse(
      browseValue.contains("C1"),
      "Browse must keep the network receded until a catalog card is chosen"
    )
    XCTAssertTrue(
      browseValue.contains("大黒PA"),
      "The small diagram names Daikoku PA"
    )
    XCTAssertTrue(
      browseValue.contains("东京塔"),
      "The small diagram names Tokyo Tower in the interface language"
    )
    summary.tap()
    XCTAssertTrue(element("whole-shuto-current-location", in: app).waitForExistence(timeout: 3))
    // The network map carries its OSM credit in a corner just above the
    // dock; the licence text stays one step away in Settings.
    let credit = element("whole-shuto-map-credit", in: app)
    XCTAssertTrue(credit.isHittable)
    XCTAssertTrue(credit.label.contains("© OpenStreetMap contributors"))
    XCTAssertLessThanOrEqual(
      credit.frame.maxY,
      element("whole-shuto-planning-dock", in: app).frame.minY + 1
    )
    XCTAssertFalse(
      element("route-atlas-attribution-licence", in: app).exists
    )
    XCTAssertTrue(element("whole-shuto-settings", in: app).exists)
    XCTAssertFalse(element("whole-shuto-language-settings", in: app).exists)
    XCTAssertFalse(
      element("whole-shuto-network-information", in: app).exists
    )
    // Route first: circuit experiences lead the planning dock and the
    // destination search remains available as an optional continuation.
    XCTAssertTrue(
      element("whole-shuto-circuit-experiences", in: app).exists
    )
    XCTAssertTrue(
      element(
        "whole-shuto-circuit-option-shuto.circuit.c2-inner-bayshore",
        in: app
      ).exists
    )
    XCTAssertTrue(
      element(
        "whole-shuto-circuit-option-shuto.circuit.c1-inner",
        in: app
      ).exists
    )
    XCTAssertTrue(
      element(
        "whole-shuto-circuit-option-shuto.circuit.c1-outer",
        in: app
      ).exists
    )
    // The destination composer stays collapsed until the driver opts in.
    XCTAssertFalse(
      element("whole-shuto-destination-search", in: app).exists
    )
    let destinationToggle = element(
      "whole-shuto-destination-toggle",
      in: app
    )
    XCTAssertTrue(destinationToggle.exists)
    destinationToggle.tap()
    XCTAssertTrue(
      element("whole-shuto-destination-search", in: app)
        .waitForExistence(timeout: 3)
    )
    XCTAssertTrue(element("whole-shuto-plan-route", in: app).exists)
    destinationToggle.tap()
    assertMapFirstPlanningLayout(in: app)

    element(
      "whole-shuto-circuit-option-shuto.circuit.c1-inner",
      in: app
    ).tap()
    XCTAssertTrue(element("whole-shuto-circuit-back", in: app).waitForExistence(timeout: 3))
    let litC1 = XCTNSPredicateExpectation(
      predicate: NSPredicate(
        format: "value CONTAINS %@",
        "C1"
      ),
      object: networkMap
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [litC1], timeout: 3),
      .completed,
      "Selecting C1 Inner must light only that member on the network map"
    )

    let homeScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    homeScreenshot.name = "Whole Shuto route-first home"
    homeScreenshot.lifetime = .keepAlways
    add(homeScreenshot)
  }

  func testMapAttributionStaysVisibleAboveTheDock() {
    continueAfterFailure = false
    let app = XCUIApplication()
    // The replay is held on the surface leg, before any junction inset
    // rises over the foot of the map. Pausing it after launch raced the
    // 20x replay: on a slow runner it reached the expressway, and the
    // track map that replaces the geographic one there, first.
    app.launchArguments = [
      "-WHOLE-SHUTO-NAVIGATION-PREVIEW",
      "-HOLD-NAVIGATION-REPLAY",
      "-app.kaidoroutes.language.interface",
      "ja-JP",
    ]
    app.launchSilently()
    let map = element("whole-shuto-geographic-map", in: app)
    XCTAssertTrue(map.waitForExistence(timeout: 15))
    let playback = app.buttons["whole-shuto-preview-playback"]
    XCTAssertTrue(playback.waitForExistence(timeout: 5))
    XCTAssertEqual(playback.value as? String, "PAUSED")
    XCTAssertFalse(element("whole-shuto-junction-inset", in: app).exists)

    let credit = element("whole-shuto-map-credit", in: app)
    let dockTop = element("whole-shuto-position-state", in: app)
    // MapKit's Legal link is the one link inside the map; it and the Maps
    // logo beside it must clear both the OSM credit and the dock. XCUITest
    // never reports MapKit's own link as hittable, so its frame is checked.
    let legal = map.links.firstMatch
    XCTAssertTrue(legal.waitForExistence(timeout: 15))
    XCTAssertTrue(app.frame.contains(legal.frame))
    XCTAssertTrue(credit.isHittable)
    XCTAssertLessThanOrEqual(legal.frame.maxY, credit.frame.minY)
    XCTAssertLessThanOrEqual(credit.frame.maxY, dockTop.frame.minY)
    let portrait = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    portrait.name = "Geographic map attribution, portrait"
    portrait.lifetime = .keepAlways
    add(portrait)

    // The credit clears the dock on the track map too. This is checked
    // before the rotation: a tap synthesized while the interface is still
    // rotating back to portrait can miss the map toggle.
    element("whole-shuto-map-network", in: app).tap()
    XCTAssertTrue(
      element("whole-shuto-track-map", in: app).waitForExistence(timeout: 5)
    )
    XCTAssertTrue(credit.isHittable)
    XCTAssertLessThanOrEqual(credit.frame.maxY, dockTop.frame.minY)
    element("whole-shuto-map-geographic", in: app).tap()
    XCTAssertTrue(legal.waitForExistence(timeout: 15))

    addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
    XCUIDevice.shared.orientation = .landscapeLeft
    let landscapeLayout = XCTNSPredicateExpectation(
      predicate: NSPredicate { object, _ in
        guard let app = object as? XCUIApplication else { return false }
        return app.frame.width > app.frame.height
          && legal.exists
          && legal.frame.maxY <= credit.frame.minY
          && credit.frame.maxY <= app.frame.maxY
      },
      object: app
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [landscapeLayout], timeout: 5),
      .completed
    )
    XCTAssertTrue(app.frame.contains(legal.frame))
    XCTAssertTrue(credit.isHittable)
    let landscape = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    landscape.name = "Geographic map attribution, landscape"
    landscape.lifetime = .keepAlways
    add(landscape)
  }

  func testWholeShutoInformationExposesPrivacyPolicyAndBuildVersion() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-app.kaidoroutes.language.interface",
      "en",
    ]
    app.launchSilently()
    returnWholeShutoToPlanning(in: app)

    let settings = element("whole-shuto-settings", in: app)
    XCTAssertTrue(settings.waitForExistence(timeout: 5))
    settings.tap()
    XCTAssertTrue(
      element("whole-shuto-settings-form", in: app)
        .waitForExistence(timeout: 3)
    )
    // The attribution section sits below the fold of a Form that keeps
    // growing, and a Form row that has not been scrolled to has not been
    // instantiated, so both rows have to be revealed rather than asserted
    // into existence where they happen to sit today.
    _ = revealInformationRow("route-atlas-attribution-source", in: app)

    // The map data licence text now hangs off the attribution row itself,
    // so "About this map" carries source and licence together.
    let mapDataLicense = revealInformationRow(
      "route-atlas-attribution-licence",
      in: app
    )
    mapDataLicense.tap()
    let mapDataLicenseDocument = element(
      "whole-shuto-map-data-license-document",
      in: app
    )
    XCTAssertTrue(mapDataLicenseDocument.waitForExistence(timeout: 3))
    XCTAssertTrue(
      mapDataLicenseDocument.label.contains("Open Database License")
    )
    XCTAssertTrue(
      mapDataLicenseDocument.label.contains("OpenStreetMap contributors")
    )
    let back = app.navigationBars.buttons.firstMatch
    XCTAssertTrue(back.waitForExistence(timeout: 2))
    back.tap()

    XCTAssertTrue(
      revealInformationRow("whole-shuto-non-affiliation", in: app).label
        .contains("Metropolitan Expressway Company Limited")
    )
    let locationPrivacy = revealInformationRow(
      "whole-shuto-location-privacy",
      in: app
    )
    let locationText = locationPrivacy.label + " "
      + (locationPrivacy.value as? String ?? "")
    XCTAssertTrue(locationText.contains("Not sent to Kaido"), locationText)
    XCTAssertTrue(locationText.contains("Apple Maps"), locationText)
    _ = revealInformationRow("whole-shuto-privacy-policy", in: app)
    let sourceLicense = revealInformationRow(
      "whole-shuto-source-license",
      in: app
    )
    sourceLicense.tap()
    let licenseDocument = element(
      "whole-shuto-source-license-document",
      in: app
    )
    XCTAssertTrue(licenseDocument.waitForExistence(timeout: 3))
    XCTAssertTrue(licenseDocument.label.contains("Apache License"))
    XCTAssertTrue(back.waitForExistence(timeout: 2))
    back.tap()
    let version = revealInformationRow("whole-shuto-app-version", in: app)
    let versionValue = try? XCTUnwrap(version.value as? String)
    XCTAssertNotNil(
      versionValue?.range(
        of: #"^[0-9]+\.[0-9]+\.[0-9]+ \([1-9][0-9]*\)$"#,
        options: .regularExpression
      )
    )
  }

  func testWholeShutoSettingsSwitchHighwayPreference() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-app.kaidoroutes.language.interface",
      "en",
      "-app.kaidoroutes.surface-route.preference",
      "PREFER_HIGHWAYS",
    ]
    app.launchSilently()
    returnWholeShutoToPlanning(in: app)

    let settings = element("whole-shuto-settings", in: app)
    XCTAssertTrue(settings.waitForExistence(timeout: 5))
    settings.tap()

    let preference = element(
      "whole-shuto-surface-route-preference",
      in: app
    )
    XCTAssertTrue(preference.waitForExistence(timeout: 3))
    XCTAssertTrue(
      [preference.label, preference.value as? String ?? ""]
        .contains { $0.contains("Prefer highways") }
    )
    preference.tap()

    let fastest = element(
      "whole-shuto-surface-route-preference-avoid-highways",
      in: app
    )
    XCTAssertTrue(fastest.waitForExistence(timeout: 3))
    fastest.tap()
    XCTAssertTrue(
      [preference.label, preference.value as? String ?? ""]
        .contains { $0.contains("Avoid when possible") }
    )

    let screenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    screenshot.name = "Whole Shuto highway preference"
    screenshot.lifetime = .keepAlways
    add(screenshot)
  }

  func testSettingsSheetCanBePulledDownAndReopened() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let settings = element("whole-shuto-settings", in: app)
    XCTAssertTrue(settings.waitForExistence(timeout: 5))
    settings.tap()
    let form = element("whole-shuto-settings-form", in: app)
    XCTAssertTrue(form.waitForExistence(timeout: 3))

    let sheetTop = app.coordinate(
      withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)
    )
    let sheetBottom = app.coordinate(
      withNormalizedOffset: CGVector(dx: 0.5, dy: 0.88)
    )
    sheetTop.press(forDuration: 0.05, thenDragTo: sheetBottom)
    XCTAssertTrue(form.waitForNonExistence(timeout: 3))

    settings.tap()
    XCTAssertTrue(form.waitForExistence(timeout: 3))
    app.buttons["whole-shuto-settings-done"].tap()
    XCTAssertTrue(form.waitForNonExistence(timeout: 3))
  }

  func testCorruptWholeShutoCheckpointClearsSilentlyAndStaysParked() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-CORRUPT-CHECKPOINT",
      "-app.kaidoroutes.language.interface",
      "en",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    let product = element("whole-shuto-product", in: app)
    XCTAssertTrue(product.waitForExistence(timeout: 5))
    XCTAssertEqual(product.value as? String, "PLANNING")
    XCTAssertFalse(
      element("whole-shuto-checkpoint-issue", in: app).exists
    )
    app.terminate()

    let nextLaunch = XCUIApplication()
    nextLaunch.launchArguments = [
      "-app.kaidoroutes.language.interface",
      "en",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    nextLaunch.launchSilently(keepingAppState: true)
    XCTAssertTrue(
      element("whole-shuto-planning-dock", in: nextLaunch)
        .waitForExistence(timeout: 5)
    )
    XCTAssertFalse(
      element("whole-shuto-checkpoint-issue", in: nextLaunch).exists
    )
  }

  func testTrackMapPresentsWholeCircuitInOneFrame() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-TRACK-MAP-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    // The circuit review opens on the whole-route track map: one frame,
    // no zoom, replacing the semantic-zoom network diagram.
    XCTAssertTrue(
      element("whole-shuto-track-map", in: app)
        .waitForExistence(timeout: 8)
    )
    XCTAssertTrue(
      element("whole-shuto-track-map", in: app).label
        .hasSuffix("个设施的全路线轨迹图")
    )
    XCTAssertTrue(
      element("whole-shuto-review-journey", in: app)
        .waitForExistence(timeout: 8)
    )

    let trackMapScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    trackMapScreenshot.name = "Whole-route track map"
    trackMapScreenshot.lifetime = .keepAlways
    add(trackMapScreenshot)
  }

  func testCustomRouteEntryLivesAtTheCatalogFoot() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-CUSTOM-ROUTE-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    let customEntry = element("whole-shuto-custom-from-home", in: app)
    XCTAssertTrue(customEntry.waitForExistence(timeout: 8))
    customEntry.tap()
    XCTAssertTrue(
      element("whole-shuto-custom-route-preview", in: app)
        .waitForExistence(timeout: 8)
    )
    XCTAssertTrue(
      element("whole-shuto-custom-entry-search", in: app).exists
    )
    XCTAssertTrue(
      element("whole-shuto-custom-exit-search", in: app).exists
    )
    let entryCandidates = app.buttons.matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@",
        "whole-shuto-custom-entry-shuto.ic."
      )
    )
    let exitCandidates = app.buttons.matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@",
        "whole-shuto-custom-exit-shuto.ic."
      )
    )
    XCTAssertGreaterThan(entryCandidates.count, 0)
    XCTAssertGreaterThan(exitCandidates.count, 0)
    XCTAssertTrue(entryCandidates.firstMatch.isSelected)
    XCTAssertTrue(exitCandidates.firstMatch.isSelected)
    let customCandidatesScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    customCandidatesScreenshot.name = "Nearby custom entry and exit candidates"
    customCandidatesScreenshot.lifetime = .keepAlways
    add(customCandidatesScreenshot)
    let apply = element("whole-shuto-apply-custom-route", in: app)
    XCTAssertTrue(apply.waitForExistence(timeout: 8))
    // The apply action stays disabled until the current-location origin
    // resolves for the round trip.
    let enabled = NSPredicate(format: "isEnabled == true")
    let enabledExpectation = XCTNSPredicateExpectation(
      predicate: enabled, object: apply
    )
    XCTAssertEqual(
      XCTWaiter().wait(for: [enabledExpectation], timeout: 20),
      .completed
    )
    apply.tap()
    // Applying from the home catalog opens review as a round trip.
    let product = element("whole-shuto-product", in: app)
    XCTAssertTrue(product.waitForExistence(timeout: 8))
    XCTAssertEqual(product.value as? String, "REVIEW")
    XCTAssertTrue(
      element("whole-shuto-route-selection", in: app)
        .waitForExistence(timeout: 8)
    )
  }

  func testPlanningDockCanCollapseByDragAndReopenByTap() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let dock = element("whole-shuto-planning-dock", in: app)
    let handle = element("whole-shuto-planning-dock-handle", in: app)
    XCTAssertTrue(handle.waitForExistence(timeout: 5))
    XCTAssertEqual(dock.value as? String, "EXPANDED")

    handle.swipeDown(velocity: .fast)
    XCTAssertEqual(dock.value as? String, "COLLAPSED")
    XCTAssertTrue(
      element("whole-shuto-planning-dock-summary", in: app).exists
    )

    let summary = element("whole-shuto-planning-dock-summary", in: app)
    waitForLayoutSettlement()
    let collapsedDock = element("whole-shuto-planning-dock", in: app)
    XCTAssertLessThanOrEqual(
      summary.frame.height,
      72,
      "The collapsed planning content must use normal phone control density."
    )
    XCTAssertLessThanOrEqual(
      collapsedDock.frame.height,
      100,
      "The collapsed dock may add only the phone bottom safe area."
    )
    XCTAssertGreaterThanOrEqual(
      collapsedDock.frame.maxY,
      app.frame.maxY - 40,
      "The collapsed planning dock must stay attached to the phone bottom edge."
    )
    let collapsedScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    collapsedScreenshot.name = "Compact route planning dock"
    collapsedScreenshot.lifetime = .keepAlways
    add(collapsedScreenshot)
    summary.tap()
    XCTAssertEqual(dock.value as? String, "EXPANDED")
    XCTAssertTrue(
      element("whole-shuto-circuit-experiences", in: app).exists
    )
  }

  func testExactCustomRouteWithReviewedGuidanceStartsLiveNavigation() {
    assertExactCustomRouteStartsLiveNavigation(
      previewArgument: "-WHOLE-SHUTO-DYNAMIC-CUSTOM-ROUTE-PREVIEW"
    )
  }

  func testShibuyaToGinzaCustomRouteStartsLiveNavigation() {
    assertExactCustomRouteStartsLiveNavigation(
      previewArgument:
        "-WHOLE-SHUTO-SHIBUYA-GINZA-LIVE-ROUTE-PREVIEW"
    )
  }

  func testRoute2ToGinzaCustomRouteStartsLiveNavigation() {
    assertExactCustomRouteStartsLiveNavigation(
      previewArgument:
        "-WHOLE-SHUTO-ROUTE-2-LIVE-ROUTE-PREVIEW"
    )
  }

  func testMeguroToGinzaCustomRouteStartsLiveNavigation() {
    assertExactCustomRouteStartsLiveNavigation(
      previewArgument:
        "-WHOLE-SHUTO-MEGURO-LIVE-ROUTE-PREVIEW"
    )
  }

  func testShibaParkToShinjukuCustomRouteStartsLiveNavigation() {
    assertExactCustomRouteStartsLiveNavigation(
      previewArgument:
        "-WHOLE-SHUTO-C1-ROUTE-4-LIVE-ROUTE-PREVIEW"
    )
  }

  private func assertExactCustomRouteStartsLiveNavigation(
    previewArgument: String
  ) {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.resetAuthorizationStatus(for: .location)
    app.launchArguments = [
      previewArgument,
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    let product = element("whole-shuto-product", in: app)
    XCTAssertTrue(product.waitForExistence(timeout: 8))
    XCTAssertEqual(product.value as? String, "REVIEW")
    let reviewJourney = app.buttons["whole-shuto-review-journey"]
    XCTAssertTrue(reviewJourney.waitForExistence(timeout: 8))
    let reviewReady = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "isEnabled == true"),
      object: reviewJourney
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [reviewReady], timeout: 8),
      .completed
    )
    reviewJourney.tap()

    let startLiveDrive = app.buttons["whole-shuto-start-live-drive"]
    XCTAssertTrue(startLiveDrive.waitForExistence(timeout: 8))
    let liveReady = XCTNSPredicateExpectation(
      predicate: NSPredicate(
        format: "isEnabled == true AND value == %@",
        "AVAILABLE"
      ),
      object: startLiveDrive
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [liveReady], timeout: 12),
      .completed
    )
    XCTAssertFalse(
      element("whole-shuto-live-drive-blocker", in: app).exists
    )
    startLiveDrive.tap()
    allowLocationWhenInUse()
    let liveEntry = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", "SURFACE_ACCESS"),
      object: product
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [liveEntry], timeout: 8),
      .completed
    )
    XCTAssertTrue(
      element("whole-shuto-position-state", in: app)
        .waitForExistence(timeout: 5)
    )
    let livePosition = element("whole-shuto-current-position", in: app)
    XCTAssertTrue(livePosition.waitForExistence(timeout: 5))
    XCTAssertEqual(livePosition.label, "当前位置")
  }

  func testCircuitSelectionOffersEntrancesAndLaps() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.resetAuthorizationStatus(for: .location)
    setTestLocation(latitude: 35.6586, longitude: 139.7454)
    app.launchArguments = [
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    let circuitCard = previewCircuit("shuto.circuit.c2-inner-bayshore", in: app)
    circuitCard.tap()
    allowLocationWhenInUse()
    XCTAssertTrue(
      element("whole-shuto-circuit-back", in: app)
        .waitForExistence(timeout: 5)
    )

    // The panel derives the pairing (entrance → exit plus tariff band)
    // asynchronously, keeps a lap control for loops, and offers one start
    // action; a lap change is reflected before any journey starts.
    let lapsValue = element("whole-shuto-circuit-laps", in: app)
    XCTAssertTrue(lapsValue.waitForExistence(timeout: 5))
    XCTAssertTrue(
      element("whole-shuto-start-circuit", in: app).exists
    )
    let pairing = element("whole-shuto-circuit-pairing", in: app)
    XCTAssertTrue(pairing.waitForExistence(timeout: 15))
    XCTAssertTrue(pairing.label.contains("根据当前位置推荐"))
    XCTAssertTrue(pairing.label.contains("推荐出口"))
    XCTAssertTrue(
      element("whole-shuto-circuit-pairing-tariff", in: app)
        .waitForExistence(timeout: 10)
    )
    // Ranked entrance alternatives stay one disclosure away.
    element("whole-shuto-circuit-alternatives", in: app).tap()
    XCTAssertTrue(
      app.descendants(matching: .any).matching(
        NSPredicate(
          format: "identifier BEGINSWITH %@",
          "whole-shuto-circuit-entrance-"
        )
      ).firstMatch.waitForExistence(timeout: 5)
    )

    // The exit is the driver's to fix as well: the priced exit list is one
    // disclosure away, and choosing one replaces the recommendation.
    element("whole-shuto-circuit-alternatives", in: app).tap()
    element("whole-shuto-circuit-exit-alternatives", in: app).tap()
    let exitRows = app.descendants(matching: .any).matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@",
        "whole-shuto-circuit-exit-shuto.ic."
      )
    )
    XCTAssertTrue(exitRows.firstMatch.waitForExistence(timeout: 5))
    XCTAssertGreaterThan(exitRows.count, 1)
    exitRows.element(boundBy: 1).tap()
    // Choosing an exit re-derives the pairing, and the pairing row is
    // replaced by a progress row until it lands, so wait for the row itself
    // to return; it gets the same bound as the first derivation above.
    let exitChosen = expectation(
      for: NSPredicate(
        format: "exists == true AND label CONTAINS %@",
        "已选择的入口和出口"
      ),
      evaluatedWith: pairing
    )
    wait(for: [exitChosen], timeout: 15)
    XCTAssertFalse(pairing.label.contains("推荐出口"))
    let exitScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    exitScreenshot.name = "Whole Shuto experience with a chosen exit"
    exitScreenshot.lifetime = .keepAlways
    add(exitScreenshot)

    element("whole-shuto-circuit-laps-increase", in: app).tap()
    let lapsUpdated = expectation(
      for: NSPredicate(format: "value == %@", "2"),
      evaluatedWith: lapsValue
    )
    wait(for: [lapsUpdated], timeout: 5)

    // Dismissing the draft returns to the circuit cards.
    element("whole-shuto-circuit-back", in: app).tap()
    XCTAssertTrue(circuitCard.waitForExistence(timeout: 5))
  }

  func testHatsudaiC1ShowsLocalPairingTariffAndBackAction() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-HATSUDAI-C1-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
      // Yoyogi is on Route 4, not on C1: it is offered for a C1 circuit
      // only under "Prefer highways", which lets an entrance off the loop
      // join it at a junction. Under "Avoid when possible" the
      // recommendation is correctly the nearest entrance on C1 itself, 5 km
      // away, so this test names the preference it is about instead of
      // relying on the product default.
      "-app.kaidoroutes.surface-route.preference",
      "PREFER_HIGHWAYS",
    ]
    app.launchSilently()

    let circuitCard = element(
      "whole-shuto-circuit-option-shuto.circuit.c1-inner",
      in: app
    )
    XCTAssertTrue(circuitCard.waitForExistence(timeout: 5))
    circuitCard.tap()

    let pairing = element("whole-shuto-circuit-pairing", in: app)
    XCTAssertTrue(pairing.waitForExistence(timeout: 15))
    XCTAssertTrue(pairing.label.contains("代々木"))
    XCTAssertTrue(pairing.label.contains("推荐出口"))

    let tariff = element("whole-shuto-circuit-pairing-tariff", in: app)
    XCTAssertTrue(tariff.waitForExistence(timeout: 5))
    XCTAssertFalse(tariff.label.contains("最低费用方案"))
    XCTAssertFalse(tariff.label.contains("推荐 ·"))

    let screenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    screenshot.name = "Hatsudai C1 location recommendation"
    screenshot.lifetime = .keepAlways
    add(screenshot)

    let back = element("whole-shuto-circuit-back", in: app)
    XCTAssertTrue(back.exists)
    back.tap()
    XCTAssertTrue(circuitCard.waitForExistence(timeout: 5))

    circuitCard.tap()
    let start = element("whole-shuto-start-circuit", in: app)
    XCTAssertTrue(start.waitForExistence(timeout: 10))
    // The button exists during planning. Wait for the new pairing just as
    // on the first visit, then read the button after the dock has changed.
    XCTAssertTrue(pairing.waitForExistence(timeout: 15))
    XCTAssertTrue(pairing.label.contains("代々木"))
    XCTAssertTrue(start.isEnabled)
    start.tap()

    let routeTitle = element("whole-shuto-route-summary-title", in: app)
    XCTAssertTrue(routeTitle.waitForExistence(timeout: 10))
    // Yoyogi reaches C1 over Route 4 alone. The Route 4 Hatsudai entrance
    // serves only the down carriageway; it was recommended here only while
    // Hatagaya's up ramp was bound to it.
    XCTAssertTrue(routeTitle.label.contains("4 · 高速4号新宿線"))
    XCTAssertTrue(routeTitle.label.contains("C1 · 高速都心環状線"))
  }

  func testDestinationSearchSelectsOneResolvedPlace() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-SEARCH-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    // The destination composer is a collapsed optional continuation.
    let destinationToggle = element(
      "whole-shuto-destination-toggle",
      in: app
    )
    XCTAssertTrue(destinationToggle.waitForExistence(timeout: 5))
    destinationToggle.tap()
    let destination = app.textFields[
      "whole-shuto-destination-search"
    ]
    XCTAssertTrue(destination.waitForExistence(timeout: 5))
    destination.tap()
    destination.typeText("东京")
    XCTAssertFalse(app.buttons["whole-shuto-plan-route"].isEnabled)
    app.buttons["whole-shuto-destination-search-submit"].tap()

    let suggestion = app.buttons[
      "whole-shuto-place-suggestion-preview.tokyo-tower"
    ]
    XCTAssertTrue(suggestion.waitForExistence(timeout: 5))

    let suggestionsScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    suggestionsScreenshot.name = "Whole Shuto destination suggestions"
    suggestionsScreenshot.lifetime = .keepAlways
    add(suggestionsScreenshot)

    // Choosing the place is the last step: routes are found without a
    // separate "Find routes" tap once the origin is known.
    suggestion.tap()
    XCTAssertTrue(
      element("whole-shuto-route-selection", in: app)
        .waitForExistence(timeout: 5)
    )
    XCTAssertEqual(
      element("whole-shuto-product", in: app).value as? String,
      "REVIEW"
    )
    XCTAssertTrue(
      element("whole-shuto-route-option-0", in: app).isSelected
    )
    let recommendedRouteValue =
      element("whole-shuto-route-option-0", in: app).value as? String
    XCTAssertTrue(recommendedRouteValue?.contains("全程约") == true)
    XCTAssertTrue(recommendedRouteValue?.contains("分钟") == true)
    let reviewJourney = app.buttons["whole-shuto-review-journey"]
    XCTAssertTrue(reviewJourney.isEnabled)

    let plannedRoutesScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    plannedRoutesScreenshot.name = "Whole Shuto planned destination routes"
    plannedRoutesScreenshot.lifetime = .keepAlways
    add(plannedRoutesScreenshot)

    reviewJourney.tap()
    XCTAssertTrue(
      element("whole-shuto-journey-review", in: app)
        .waitForExistence(timeout: 3)
    )
    XCTAssertTrue(
      element("whole-shuto-journey-total-distance", in: app).exists
    )
    XCTAssertTrue(
      element("whole-shuto-journey-estimated-duration", in: app).exists
    )
    XCTAssertTrue(element("whole-shuto-access-leg", in: app).exists)
    XCTAssertTrue(element("whole-shuto-expressway-leg", in: app).exists)
    XCTAssertTrue(element("whole-shuto-egress-leg", in: app).exists)
    XCTAssertEqual(
      element("whole-shuto-passage-status", in: app).value as? String,
      "REALTIME_UNCONFIRMED"
    )
    XCTAssertTrue(
      [
        "ACTIVE_MINIMUM_BAND · 2026-09-12",
        "ACTIVE_ESTIMATED · 2026-09-12",
        "ACTIVE_MAXIMUM · 2026-09-12",
      ].contains(
        element("whole-shuto-toll-status", in: app).value as? String
          ?? ""
      )
    )
    XCTAssertEqual(
      element("whole-shuto-guidance-language", in: app).value as? String,
      "ja-JP"
    )
    XCTAssertTrue(
      app.buttons["whole-shuto-start-simulation"].isEnabled
    )

    let reviewScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    reviewScreenshot.name = "Whole Shuto pre-drive journey review"
    reviewScreenshot.lifetime = .keepAlways
    add(reviewScreenshot)
  }

  func testDestinationSearchPrefersBundledDirectionalIC() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-CUSTOM-ROUTE-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let destinationToggle = element(
      "whole-shuto-destination-toggle",
      in: app
    )
    XCTAssertTrue(destinationToggle.waitForExistence(timeout: 5))
    destinationToggle.tap()
    let destination = app.textFields[
      "whole-shuto-destination-search"
    ]
    XCTAssertTrue(destination.waitForExistence(timeout: 5))
    destination.tap()
    destination.typeText("芝浦")

    let bundledIC = app.buttons[
      "whole-shuto-place-suggestion-shuto-facility:shuto.ic.1-haneda.shibaura"
    ]
    XCTAssertTrue(bundledIC.waitForExistence(timeout: 5))
    XCTAssertTrue(bundledIC.label.contains("芝浦 IC"))
    XCTAssertTrue(bundledIC.label.contains("1"))
  }

  func testCustomRouteFallsBackToASearchableManualOrigin() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-LOCATION-DENIED-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let customRoute = element("whole-shuto-custom-from-home", in: app)
    XCTAssertTrue(customRoute.waitForExistence(timeout: 5))
    customRoute.tap()
    let origin = app.textFields["whole-shuto-manual-origin"]
    XCTAssertTrue(origin.waitForExistence(timeout: 3))
    origin.tap()
    origin.typeText("芝浦")

    let bundledIC = app.buttons[
      "whole-shuto-place-suggestion-shuto-facility:shuto.ic.1-haneda.shibaura"
    ]
    XCTAssertTrue(bundledIC.waitForExistence(timeout: 5))
    bundledIC.tap()

    customRoute.tap()
    XCTAssertTrue(
      element("whole-shuto-custom-route-preview", in: app)
        .waitForExistence(timeout: 5)
    )
    XCTAssertFalse(
      element("whole-shuto-custom-entry-empty", in: app).exists
    )
    XCTAssertFalse(
      element("whole-shuto-custom-exit-empty", in: app).exists
    )
  }

  func testWholeShutoSavedRoutePersistsAndReopensInCurrentSnapshot() {
    continueAfterFailure = false
    let savedRouteName = "Tokyo Yokohama Snapshot"

    let authoringApp = XCUIApplication()
    authoringApp.launchArguments = [
      "-WHOLE-SHUTO-ROUTE-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "en",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    authoringApp.launchSilently()

    let product = element("whole-shuto-product", in: authoringApp)
    XCTAssertTrue(product.waitForExistence(timeout: 5))
    XCTAssertEqual(product.value as? String, "REVIEW")
    let selectedRoute = element(
      "whole-shuto-route-option-0",
      in: authoringApp
    )
    XCTAssertTrue(selectedRoute.waitForExistence(timeout: 5))
    XCTAssertTrue(selectedRoute.isSelected)
    let selectedRouteValue = selectedRoute.value as? String ?? ""
    XCTAssertTrue(selectedRouteValue.contains("銀座 entry"))
    XCTAssertTrue(selectedRouteValue.contains("横浜公園 exit"))

    let reviewJourney = authoringApp.buttons[
      "whole-shuto-review-journey"
    ]
    XCTAssertTrue(reviewJourney.waitForExistence(timeout: 5))
    let reviewReady = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "isEnabled == true"),
      object: reviewJourney
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [reviewReady], timeout: 5),
      .completed
    )
    reviewJourney.tap()
    XCTAssertTrue(
      element("whole-shuto-journey-review", in: authoringApp)
        .waitForExistence(timeout: 5)
    )

    let nameField = reveal("saved-route-name", in: authoringApp)
    nameField.tap()
    nameField.typeText(savedRouteName + "\n")
    XCTAssertEqual(nameField.value as? String, savedRouteName)
    XCTAssertTrue(authoringApp.keyboards.firstMatch.waitForNonExistence(timeout: 3))
    reveal("saved-route-save", in: authoringApp).tap()
    XCTAssertTrue(
      element("saved-route-save-success", in: authoringApp)
        .waitForExistence(timeout: 5)
    )
    authoringApp.terminate()

    let reopeningApp = XCUIApplication()
    reopeningApp.launchArguments = [
      "-RESET-NAVIGATION-CHECKPOINT",
      "-WHOLE-SHUTO-CUSTOM-ROUTE-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "en",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    reopeningApp.launchSilently(keepingAppState: true)

    let savedRoutes = element(
      "whole-shuto-saved-routes",
      in: reopeningApp
    )
    XCTAssertTrue(savedRoutes.waitForExistence(timeout: 5))
    XCTAssertEqual(savedRoutes.value as? String, "1")
    savedRoutes.tap()
    let savedRouteSheet = element(
      "whole-shuto-saved-route-sheet",
      in: reopeningApp
    )
    XCTAssertTrue(savedRouteSheet.waitForExistence(timeout: 5))
    XCTAssertTrue(
      reopeningApp.staticTexts[savedRouteName]
        .waitForExistence(timeout: 5)
    )
    XCTAssertTrue(
      reopeningApp.staticTexts["Available"]
        .waitForExistence(timeout: 5)
    )

    let openSavedRoute = reopeningApp.buttons.matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@",
        "saved-route-open-"
      )
    ).firstMatch
    XCTAssertTrue(openSavedRoute.waitForExistence(timeout: 5))
    XCTAssertEqual(openSavedRoute.value as? String, "Available")
    openSavedRoute.tap()
    XCTAssertTrue(savedRouteSheet.waitForNonExistence(timeout: 5))

    let reopenedProduct = element(
      "whole-shuto-product",
      in: reopeningApp
    )
    let reopenedReview = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", "REVIEW"),
      object: reopenedProduct
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [reopenedReview], timeout: 5),
      .completed
    )
    XCTAssertTrue(
      element("whole-shuto-route-selection", in: reopeningApp)
        .waitForExistence(timeout: 5)
    )
    let reopenedRoute = element(
      "whole-shuto-route-option-0",
      in: reopeningApp
    )
    XCTAssertTrue(reopenedRoute.waitForExistence(timeout: 5))
    XCTAssertTrue(reopenedRoute.isSelected)
    XCTAssertFalse(
      element("whole-shuto-customize-route", in: reopeningApp).isSelected
    )
    let reopenedRouteValue = reopenedRoute.value as? String ?? ""
    XCTAssertTrue(reopenedRouteValue.contains("銀座 entry"))
    XCTAssertTrue(reopenedRouteValue.contains("横浜公園 exit"))
  }

  func testDeniedLocationRequiresAManualOriginBeforeRouteSearch() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-LOCATION-DENIED-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let destinationToggle = element(
      "whole-shuto-destination-toggle",
      in: app
    )
    XCTAssertTrue(destinationToggle.waitForExistence(timeout: 5))
    destinationToggle.tap()
    let origin = app.textFields["whole-shuto-manual-origin"]
    let destination = app.textFields[
      "whole-shuto-destination-search"
    ]
    let planRoute = app.buttons["whole-shuto-plan-route"]
    XCTAssertTrue(origin.waitForExistence(timeout: 5))
    XCTAssertTrue(destination.exists)
    XCTAssertFalse(planRoute.isEnabled)

    destination.tap()
    destination.typeText("芝浦")
    XCTAssertFalse(planRoute.isEnabled)
    app.buttons["whole-shuto-destination-search-submit"].tap()
    let shibaura = app.buttons["whole-shuto-place-suggestion-shuto-facility:shuto.ic.1-haneda.shibaura"]
    XCTAssertTrue(shibaura.waitForExistence(timeout: 5))
    shibaura.tap()
    XCTAssertFalse(planRoute.isEnabled)

    origin.tap()
    origin.typeText("銀座")
    XCTAssertFalse(planRoute.isEnabled)
    app.buttons["whole-shuto-origin-search-submit"].tap()
    let ginza = app.buttons["whole-shuto-place-suggestion-shuto-facility:shuto.ic.c1.ginza"]
    XCTAssertTrue(ginza.waitForExistence(timeout: 5))
    ginza.tap()
    // The second end completes the pair, so routes are found at once.
    XCTAssertTrue(
      element("whole-shuto-route-selection", in: app)
        .waitForExistence(timeout: 5)
    )

    let manualOriginScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    manualOriginScreenshot.name = "Whole Shuto manual origin required"
    manualOriginScreenshot.lifetime = .keepAlways
    add(manualOriginScreenshot)
  }

  func testUnavailableSurfaceLegsKeepJourneyReviewBlocked() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-SURFACE-FAILURE-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let surfaceStatus = element(
      "whole-shuto-surface-route-status",
      in: app
    )
    XCTAssertTrue(surfaceStatus.waitForExistence(timeout: 5))
    let unavailable = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", "UNAVAILABLE"),
      object: surfaceStatus
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [unavailable], timeout: 3),
      .completed
    )
    XCTAssertTrue(
      app.buttons["whole-shuto-retry-surface-route"].exists
    )
    XCTAssertFalse(
      app.buttons["whole-shuto-review-journey"].exists
    )
    XCTAssertFalse(
      app.buttons["whole-shuto-start-simulation"].exists
    )

    let screenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    screenshot.name = "Whole Shuto unavailable surface legs"
    screenshot.lifetime = .keepAlways
    add(screenshot)
  }

  func testWholeShutoArrivalHasOneClearFinishAction() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-ARRIVAL-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let product = element("whole-shuto-product", in: app)
    XCTAssertTrue(product.waitForExistence(timeout: 5))
    XCTAssertEqual(product.value as? String, "COMPLETED")
    XCTAssertTrue(
      element("whole-shuto-arrival-dock", in: app)
        .waitForExistence(timeout: 5)
    )
    XCTAssertTrue(
      element("whole-shuto-arrival-destination", in: app)
        .label.contains("横浜中華街")
    )
    XCTAssertTrue(
      element("whole-shuto-arrival-distance", in: app).exists
    )
    XCTAssertFalse(
      app.buttons["whole-shuto-preview-step"].exists
    )
    XCTAssertFalse(
      app.buttons["whole-shuto-preview-playback"].exists
    )

    let arrivalScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    arrivalScreenshot.name = "Whole Shuto completed journey"
    arrivalScreenshot.lifetime = .keepAlways
    add(arrivalScreenshot)

    app.buttons["whole-shuto-finish-journey"].tap()
    XCTAssertTrue(
      element("whole-shuto-planning-dock", in: app)
        .waitForExistence(timeout: 5)
    )
    XCTAssertEqual(product.value as? String, "PLANNING")
    XCTAssertFalse(
      element("whole-shuto-arrival-dock", in: app).exists
    )
  }

  func testWholeShutoActivePreviewRequiresConfirmationToEnd() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-NAVIGATION-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let product = element("whole-shuto-product", in: app)
    let playback = app.buttons["whole-shuto-preview-playback"]
    XCTAssertTrue(product.waitForExistence(timeout: 5))
    XCTAssertTrue(playback.waitForExistence(timeout: 5))
    XCTAssertEqual(playback.value as? String, "PLAYING")

    app.buttons["whole-shuto-end-journey"].tap()
    let endAlert = app.alerts["结束本次预演？"]
    XCTAssertTrue(endAlert.waitForExistence(timeout: 3))
    XCTAssertEqual(playback.value as? String, "PAUSED")
    let pausedPhase = product.value as? String
    XCTAssertNotNil(pausedPhase)
    let phaseChanged = XCTNSPredicateExpectation(
      predicate: NSPredicate { object, _ in
        (object as? XCUIElement)?.value as? String != pausedPhase
      },
      object: product
    )
    phaseChanged.isInverted = true
    wait(for: [phaseChanged], timeout: 1)

    endAlert.buttons["继续预演"].tap()
    XCTAssertFalse(endAlert.exists)
    XCTAssertEqual(playback.value as? String, "PLAYING")

    app.buttons["whole-shuto-end-journey"].tap()
    XCTAssertTrue(endAlert.waitForExistence(timeout: 3))
    endAlert.buttons["结束预演"].tap()
    XCTAssertTrue(
      element("whole-shuto-planning-dock", in: app)
        .waitForExistence(timeout: 5)
    )
    XCTAssertEqual(product.value as? String, "PLANNING")
  }

  func testWholeShutoRouteAndJunctionPreviewAreMapFirst() {
    continueAfterFailure = false
    let routeApp = XCUIApplication()
    routeApp.launchArguments = [
      "-WHOLE-SHUTO-ROUTE-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    routeApp.launchSilently()

    let product = element("whole-shuto-product", in: routeApp)
    XCTAssertTrue(product.waitForExistence(timeout: 5))
    XCTAssertEqual(product.value as? String, "REVIEW")
    // Review opens on the self-drawn presentation (track map when the
    // layout resolves, network diagram otherwise).
    XCTAssertTrue(
      element("whole-shuto-track-map", in: routeApp).exists
        || element("whole-shuto-network-map", in: routeApp).exists
    )
    XCTAssertTrue(element("whole-shuto-route-selection", in: routeApp).exists)
    XCTAssertTrue(element("whole-shuto-route-option-0", in: routeApp).exists)
    let customizeRoute = element(
      "whole-shuto-customize-route",
      in: routeApp
    )
    XCTAssertTrue(customizeRoute.exists)
    let routeSelectionScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    routeSelectionScreenshot.name = "Whole Shuto route selection"
    routeSelectionScreenshot.lifetime = .keepAlways
    add(routeSelectionScreenshot)

    let recommendedRoute = element(
      "whole-shuto-route-option-0",
      in: routeApp
    )
    let alternativeRoute = element(
      "whole-shuto-route-option-1",
      in: routeApp
    )
    let recommendedValue = recommendedRoute.value as? String ?? ""
    let alternativeValue = alternativeRoute.value as? String ?? ""
    for value in [recommendedValue, alternativeValue] {
      XCTAssertTrue(value.contains("入口"))
      XCTAssertTrue(value.contains("出口"))
      XCTAssertFalse(value.contains("首都高"))
    }
    XCTAssertTrue(recommendedRoute.isSelected)
    alternativeRoute.tap()
    XCTAssertTrue(alternativeRoute.isSelected)
    XCTAssertFalse(recommendedRoute.isSelected)
    let routeUpdateCompleted = XCTNSPredicateExpectation(
      predicate: NSPredicate(
        format: "NOT (value CONTAINS %@)",
        "正在确认路线"
      ),
      object: alternativeRoute
    )
    XCTAssertEqual(
      XCTWaiter.wait(
        for: [routeUpdateCompleted],
        timeout: 2
      ),
      .completed
    )

    let alternativeScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    alternativeScreenshot.name = "Whole Shuto selected alternative"
    alternativeScreenshot.lifetime = .keepAlways
    add(alternativeScreenshot)

    customizeRoute.tap()
    XCTAssertTrue(
      element("whole-shuto-route-customization", in: routeApp)
        .waitForExistence(timeout: 3)
    )
    let customEntry = routeApp.buttons[
      "whole-shuto-custom-entry-shuto.ic.c1.takaracho"
    ]
    let customExit = routeApp.buttons[
      "whole-shuto-custom-exit-shuto.ic.k1.yokohamakouen"
    ]
    XCTAssertTrue(customEntry.waitForExistence(timeout: 3))
    XCTAssertTrue(customExit.waitForExistence(timeout: 3))
    customEntry.tap()
    customExit.tap()

    // A fixed exit constrains the entry list. An entrance the exit rules
    // out still answers a search, marked, and choosing it clears the exit.
    let entrySearch = routeApp.textFields["whole-shuto-custom-entry-search"]
    entrySearch.tap()
    entrySearch.typeText("三溪園")
    let unpairableEntry = routeApp.buttons[
      "whole-shuto-custom-entry-shuto.ic.b.sankeien"
    ]
    XCTAssertTrue(unpairableEntry.waitForExistence(timeout: 3))
    XCTAssertTrue(unpairableEntry.label.contains("无法到达出口"))
    XCTAssertTrue(
      element("whole-shuto-custom-entry-unpairable-hint", in: routeApp).exists
    )
    let unpairableScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    unpairableScreenshot.name = "Whole Shuto entrance the exit rules out"
    unpairableScreenshot.lifetime = .keepAlways
    add(unpairableScreenshot)
    unpairableEntry.tap()
    XCTAssertFalse(
      routeApp.buttons["whole-shuto-apply-custom-route"].isEnabled
    )
    entrySearch.typeText(
      String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "\n"
    )
    XCTAssertTrue(customEntry.waitForExistence(timeout: 3))
    customEntry.tap()
    XCTAssertTrue(customExit.waitForExistence(timeout: 3))
    customExit.tap()

    // The entry's own IC is ruled out as its exit the same way: one toll
    // point is not plannable as an exact entry/exit route.
    let exitSearch = routeApp.textFields["whole-shuto-custom-exit-search"]
    exitSearch.tap()
    exitSearch.typeText("宝町")
    let sameTollPointExit = routeApp.buttons[
      "whole-shuto-custom-exit-shuto.ic.c1.takaracho"
    ]
    XCTAssertTrue(sameTollPointExit.waitForExistence(timeout: 3))
    XCTAssertTrue(sameTollPointExit.label.contains("入口无法到达"))
    let sameTollPointScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    sameTollPointScreenshot.name = "Whole Shuto exit sharing the entry toll point"
    sameTollPointScreenshot.lifetime = .keepAlways
    add(sameTollPointScreenshot)
    sameTollPointExit.tap()
    XCTAssertFalse(
      routeApp.buttons["whole-shuto-apply-custom-route"].isEnabled
    )
    exitSearch.typeText(
      String(repeating: XCUIKeyboardKey.delete.rawValue, count: 2) + "\n"
    )
    XCTAssertTrue(customExit.waitForExistence(timeout: 3))
    customExit.tap()
    XCTAssertTrue(customEntry.waitForExistence(timeout: 3))
    customEntry.tap()
    let fewerJunctions = routeApp.buttons[
      "whole-shuto-custom-preference-fewer_junctions"
    ]
    XCTAssertTrue(fewerJunctions.exists)
    fewerJunctions.tap()
    XCTAssertEqual(
      element("whole-shuto-custom-route-preview", in: routeApp).value
        as? String,
      "AVAILABLE"
    )

    let customRouteScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    customRouteScreenshot.name = "Whole Shuto exact custom route"
    customRouteScreenshot.lifetime = .keepAlways
    add(customRouteScreenshot)

    let applyCustomRoute = routeApp.buttons[
      "whole-shuto-apply-custom-route"
    ]
    XCTAssertTrue(applyCustomRoute.isEnabled)
    applyCustomRoute.tap()
    XCTAssertFalse(
      element("whole-shuto-route-customization", in: routeApp)
        .waitForExistence(timeout: 1)
    )
    XCTAssertTrue(customizeRoute.isSelected)
    let customRouteValue = customizeRoute.value as? String ?? ""
    XCTAssertTrue(customRouteValue.contains("入口"))
    XCTAssertTrue(customRouteValue.contains("出口"))
    XCTAssertTrue(customRouteValue.contains("全程约"))
    XCTAssertTrue(customRouteValue.contains("分钟"))
    let reviewCustomRoute = routeApp.buttons[
      "whole-shuto-review-journey"
    ]
    XCTAssertTrue(reviewCustomRoute.exists)
    let customSurfaceRouteResolved = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "enabled == YES"),
      object: reviewCustomRoute
    )
    XCTAssertEqual(
      XCTWaiter.wait(
        for: [customSurfaceRouteResolved],
        timeout: 2
      ),
      .completed
    )
    reviewCustomRoute.tap()
    XCTAssertTrue(
      element("whole-shuto-journey-review", in: routeApp)
        .waitForExistence(timeout: 3)
    )
    XCTAssertTrue(
      (element("whole-shuto-expressway-leg", in: routeApp).value
        as? String)?.contains("C1") == true
    )
    XCTAssertTrue(
      routeApp.buttons["whole-shuto-start-simulation"].isEnabled
    )

    let appliedCustomScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    appliedCustomScreenshot.name = "Whole Shuto selected custom route"
    appliedCustomScreenshot.lifetime = .keepAlways
    add(appliedCustomScreenshot)
    routeApp.terminate()

    let junctionApp = XCUIApplication()
    junctionApp.launchArguments = [
      "-WHOLE-SHUTO-JUNCTION-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    junctionApp.launchSilently()
    XCTAssertTrue(
      element("whole-shuto-geographic-map", in: junctionApp)
        .waitForExistence(timeout: 5)
    )
    let junctionInset = element(
      "whole-shuto-junction-inset",
      in: junctionApp
    )
    XCTAssertTrue(junctionInset.waitForExistence(timeout: 5))
    XCTAssertTrue(junctionInset.label.contains("大井 JCT"))
    XCTAssertTrue(junctionInset.label.contains("左分岔"))
    XCTAssertTrue(junctionInset.label.contains("東名・中央道"))
    XCTAssertTrue(junctionInset.label.contains("暂无车道提示"))
    XCTAssertTrue(
      element("whole-shuto-guidance-instruction", in: junctionApp)
        .label.contains("向左分岔")
    )
    // The control speaks the chosen announcement mode before the speech
    // status, so a driver hears which mode produced the state.
    XCTAssertEqual(
      element("whole-shuto-guidance-speech", in: junctionApp).value
        as? String,
      "全部播报 · 等待已审核提示"
    )
    junctionApp.terminate()

    let navigationApp = XCUIApplication()
    navigationApp.launchArguments = [
      "-WHOLE-SHUTO-JUNCTION-NAVIGATION-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    navigationApp.launchSilently()
    // Expressway navigation now opens on the track map; once it appears,
    // switch to the geographic presentation to exercise its follow/free
    // camera.
    XCTAssertTrue(
      element("whole-shuto-track-map", in: navigationApp)
        .waitForExistence(timeout: 15)
    )
    element("whole-shuto-map-geographic", in: navigationApp).tap()
    XCTAssertTrue(
      element("whole-shuto-geographic-map", in: navigationApp)
        .waitForExistence(timeout: 5)
    )
    XCTAssertTrue(
      element("whole-shuto-journey-remaining", in: navigationApp)
        .waitForExistence(timeout: 5)
    )
    XCTAssertTrue(
      element("whole-shuto-next-junction", in: navigationApp)
        .waitForExistence(timeout: 5)
    )
    XCTAssertTrue(
      element("whole-shuto-guidance-card", in: navigationApp).exists
    )
    XCTAssertFalse(
      element("whole-shuto-guidance-distance", in: navigationApp)
        .label.isEmpty
    )
    XCTAssertFalse(
      element("whole-shuto-guidance-instruction", in: navigationApp)
        .label.isEmpty
    )
    XCTAssertTrue(
      element("whole-shuto-journey-remaining-time", in: navigationApp)
        .exists
    )
    let journeyProgress = element(
      "whole-shuto-journey-progress",
      in: navigationApp
    )
    XCTAssertTrue(journeyProgress.exists)
    XCTAssertTrue(
      (journeyProgress.value as? String)?.hasSuffix("%") == true
    )
    let positionState = element(
      "whole-shuto-position-state",
      in: navigationApp
    )
    XCTAssertTrue(positionState.waitForExistence(timeout: 5))
    XCTAssertTrue(
      positionState.label.contains("模拟 54 km/h · 20×")
    )
    let actorJunctionInset = element(
      "whole-shuto-junction-inset",
      in: navigationApp
    )
    XCTAssertTrue(actorJunctionInset.waitForExistence(timeout: 10))
    XCTAssertTrue(actorJunctionInset.label.contains("大井 JCT"))
    let speech = element(
      "whole-shuto-guidance-speech",
      in: navigationApp
    )
    XCTAssertTrue(speech.exists)
    XCTAssertTrue(
      ["已安排", "播报中", "已播报"].map { "全部播报 · " + $0 }.contains(
        speech.value as? String ?? ""
      )
    )
    let navigationScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    navigationScreenshot.name = "Whole Shuto route-following simulation"
    navigationScreenshot.lifetime = .keepAlways
    add(navigationScreenshot)

    let followingControl = element(
      "whole-shuto-route-following-control",
      in: navigationApp
    )
    XCTAssertTrue(followingControl.waitForExistence(timeout: 3))
    XCTAssertEqual(followingControl.value as? String, "FOLLOWING")

    // Touching the map hands the camera to the driver without asking for
    // the control first; the control then offers the way back.
    let geographicMap = element(
      "whole-shuto-geographic-map",
      in: navigationApp
    )
    geographicMap.swipeLeft()
    XCTAssertEqual(followingControl.value as? String, "FREE")
    followingControl.tap()
    XCTAssertEqual(followingControl.value as? String, "FOLLOWING")

    followingControl.tap()
    XCTAssertEqual(followingControl.value as? String, "FREE")
    geographicMap.swipeLeft()
    followingControl.tap()
    XCTAssertEqual(followingControl.value as? String, "FOLLOWING")
  }

  func testWholeShutoKasaiGuidanceIsActorDriven() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-KASAI-JUNCTION-NAVIGATION-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    let junctionInset = element(
      "whole-shuto-junction-inset",
      in: app
    )
    XCTAssertTrue(junctionInset.waitForExistence(timeout: 10))
    XCTAssertTrue(junctionInset.label.contains("葛西 JCT"))
    XCTAssertTrue(junctionInset.label.contains("左分岔"))
    XCTAssertTrue(junctionInset.label.contains("東北道・常磐道"))
    XCTAssertTrue(junctionInset.label.contains("暂无车道提示"))
    let speech = element(
      "whole-shuto-guidance-speech",
      in: app
    )
    XCTAssertTrue(speech.exists)
    XCTAssertTrue(
      ["已安排", "播报中", "已播报"].map { "全部播报 · " + $0 }.contains(
        speech.value as? String ?? ""
      )
    )

    let screenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    screenshot.name = "Whole Shuto actor-driven Kasai left branch"
    screenshot.lifetime = .keepAlways
    add(screenshot)
  }

  func testWholeShutoTatsumiGuidanceIsActorDriven() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-TATSUMI-EASTBOUND-JUNCTION-NAVIGATION-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    let junctionInset = element(
      "whole-shuto-junction-inset",
      in: app
    )
    XCTAssertTrue(junctionInset.waitForExistence(timeout: 10))
    XCTAssertTrue(junctionInset.label.contains("辰巳 JCT"))
    XCTAssertTrue(junctionInset.label.contains("左分岔"))
    XCTAssertTrue(junctionInset.label.contains("箱崎"))
    XCTAssertTrue(junctionInset.label.contains("暂无车道提示"))
    let speech = element(
      "whole-shuto-guidance-speech",
      in: app
    )
    XCTAssertTrue(speech.exists)
    XCTAssertTrue(
      ["已安排", "播报中", "已播报"].map { "全部播报 · " + $0 }.contains(
        speech.value as? String ?? ""
      )
    )

    let screenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    screenshot.name = "Whole Shuto actor-driven Tatsumi left branch"
    screenshot.lifetime = .keepAlways
    add(screenshot)
  }

  func testWholeShutoShinonomeRightBranchGuidanceIsActorDriven() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-WHOLE-SHUTO-SHINONOME-WESTBOUND-JUNCTION-NAVIGATION-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    let junctionInset = element(
      "whole-shuto-junction-inset",
      in: app
    )
    XCTAssertTrue(junctionInset.waitForExistence(timeout: 10))
    XCTAssertTrue(junctionInset.label.contains("东云 JCT"))
    XCTAssertTrue(junctionInset.label.contains("右分岔"))
    XCTAssertTrue(junctionInset.label.contains("晴海"))
    XCTAssertTrue(junctionInset.label.contains("暂无车道提示"))
    let speech = element(
      "whole-shuto-guidance-speech",
      in: app
    )
    XCTAssertTrue(speech.exists)
    XCTAssertTrue(
      ["已安排", "播报中", "已播报"].map { "全部播报 · " + $0 }.contains(
        speech.value as? String ?? ""
      )
    )

    let screenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    screenshot.name = "Whole Shuto actor-driven Shinonome right branch"
    screenshot.lifetime = .keepAlways
    add(screenshot)
  }

  func testWholeShutoForegroundLocationStartsAndStopsThroughCoreLocation() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.resetAuthorizationStatus(for: .location)
    setTestLocation(latitude: 35.6586, longitude: 139.7454)
    app.launchArguments = [
      "-WHOLE-SHUTO-PLANNING-LOCATION-QUALIFICATION",
      "-app.kaidoroutes.language.interface",
      "en",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    let locationState = element(
      "whole-shuto-planning-location-state",
      in: app
    )
    XCTAssertTrue(locationState.waitForExistence(timeout: 5))
    let currentLocation = element("whole-shuto-current-location", in: app)
    XCTAssertTrue(currentLocation.waitForExistence(timeout: 5))
    currentLocation.tap()
    allowLocationWhenInUse()
    let measured = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", "MEASURED"),
      object: locationState
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [measured], timeout: 8),
      .completed
    )

    let circuit = element(
      "whole-shuto-circuit-option-shuto.circuit.c1-inner",
      in: app
    )
    XCTAssertTrue(circuit.waitForExistence(timeout: 5))
    circuit.tap()
    let startCircuit = element("whole-shuto-start-circuit", in: app)
    XCTAssertTrue(startCircuit.waitForExistence(timeout: 5))
    let circuitReady = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "isEnabled == true"),
      object: startCircuit
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [circuitReady], timeout: 15),
      .completed
    )
    startCircuit.tap()

    XCTAssertTrue(element("whole-shuto-journey-review", in: app).waitForExistence(timeout: 8))

    let startLiveDrive = app.buttons["whole-shuto-start-live-drive"]
    XCTAssertTrue(startLiveDrive.waitForExistence(timeout: 3))
    let product = element("whole-shuto-product", in: app)
    let liveReady = XCTNSPredicateExpectation(
      predicate: NSPredicate(
        format: "isEnabled == true AND value == %@",
        "AVAILABLE"
      ),
      object: startLiveDrive
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [liveReady], timeout: 15),
      .completed
    )
    XCTAssertFalse(
      element("whole-shuto-live-drive-blocker", in: app).exists
    )
    startLiveDrive.tap()
    let liveEntry = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", "SURFACE_ACCESS"),
      object: product
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [liveEntry], timeout: 5),
      .completed
    )
    XCTAssertTrue(
      element("whole-shuto-position-state", in: app)
        .waitForExistence(timeout: 5)
    )
    let stopped = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", "STOPPED"),
      object: locationState
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [stopped], timeout: 5),
      .completed
    )

    let liveLocationState = element(
      "whole-shuto-position-state",
      in: app
    )
    let liveLocationStarted = XCTNSPredicateExpectation(
      predicate: NSPredicate(
        format: "value != %@ AND value != %@ AND value != %@",
        "INACTIVE",
        "RESUME_REQUIRED",
        "FAILED"
      ),
      object: liveLocationState
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [liveLocationStarted], timeout: 5),
      .completed
    )

    element("whole-shuto-settings", in: app).tap()
    let voiceSettings = element("whole-shuto-voice-settings", in: app)
    XCTAssertTrue(voiceSettings.waitForExistence(timeout: 5))
    XCTAssertTrue(voiceSettings.isEnabled)
    voiceSettings.tap()
    XCTAssertTrue(element("whole-shuto-speech-volume", in: app).waitForExistence(timeout: 5))
    let audition = element("whole-shuto-voice-audition", in: app)
    for _ in 0..<3 where !audition.isHittable { app.swipeUp() }
    XCTAssertTrue(audition.isEnabled)
    audition.tap()
    XCTAssertTrue(element("whole-shuto-voice-audition-complete", in: app).waitForExistence(timeout: 5))
    app.navigationBars.buttons["Settings"].tap()
    let history = app.buttons["Drive history"]
    for _ in 0..<3 where !history.isHittable { app.swipeUp() }
    XCTAssertTrue(history.isEnabled)
    history.tap()
    XCTAssertTrue(app.navigationBars["Drive history"].waitForExistence(timeout: 5))
    app.navigationBars.buttons["Settings"].tap()
    app.buttons["whole-shuto-settings-done"].tap()
    XCTAssertEqual(product.value as? String, "SURFACE_ACCESS")

    XCUIDevice.shared.press(.home)
    let backgrounded = XCTNSPredicateExpectation(
      predicate: NSPredicate { object, _ in
        (object as? XCUIApplication)?.state != .runningForeground
      },
      object: app
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [backgrounded], timeout: 5),
      .completed
    )
    app.activate()
    let foregrounded = XCTNSPredicateExpectation(
      predicate: NSPredicate { object, _ in
        (object as? XCUIApplication)?.state == .runningForeground
      },
      object: app
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [foregrounded], timeout: 5),
      .completed
    )
    XCTAssertEqual(product.value as? String, "SURFACE_ACCESS")
    XCTAssertNotEqual(liveLocationState.value as? String, "RESUME_REQUIRED")
    XCTAssertNotEqual(liveLocationState.value as? String, "FAILED")
  }

  func testWholeShutoC2RecommendedRouteExposesLiveNavigation() {
    assertWholeShutoRecommendedRouteExposesLiveNavigation(
      circuitID: "shuto.circuit.c2-inner-bayshore"
    )
  }

  func testWholeShutoLongSurfaceAccessExposesLiveNavigation() {
    assertWholeShutoRecommendedRouteExposesLiveNavigation(
      circuitID: "shuto.circuit.c1-outer",
      previewArgument: "-WHOLE-SHUTO-LONG-ACCESS-LIVE-ROUTE-PREVIEW",
      expectedAccessIdentifier: "whole-shuto-circuit-entrance-extended"
    )
  }

  func testWholeShutoC1OuterRecommendedRouteExposesLiveNavigation() {
    assertWholeShutoRecommendedRouteExposesLiveNavigation(
      circuitID: "shuto.circuit.c1-outer"
    )
  }

  func testWholeShutoDaikokuRecommendedRouteExposesLiveNavigation() {
    assertWholeShutoRecommendedRouteExposesLiveNavigation(
      circuitID: "shuto.circuit.daikoku-yokohama-loop"
    )
  }

  func testWholeShutoScenicRecommendedRouteExposesLiveNavigation() {
    assertWholeShutoRecommendedRouteExposesLiveNavigation(
      circuitID: "shuto.circuit.scenic-grand-tour"
    )
  }

  private func assertWholeShutoRecommendedRouteExposesLiveNavigation(
    circuitID: String,
    previewArgument: String =
      "-WHOLE-SHUTO-RECOMMENDED-LIVE-ROUTE-PREVIEW",
    expectedAccessIdentifier: String? = nil
  ) {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      previewArgument,
      "-app.kaidoroutes.language.interface",
      "en",
    ]
    app.launchSilently()

    let circuit = previewCircuit(circuitID, in: app)
    if circuitID == "shuto.circuit.scenic-grand-tour" {
      let parkingStop = element("whole-shuto-circuit-destination-\(circuitID)", in: app)
      XCTAssertTrue(parkingStop.exists)
      XCTAssertTrue(parkingStop.label.contains("大黒PA"))
    }
    circuit.tap()
    let startCircuit = element("whole-shuto-start-circuit", in: app)
    XCTAssertTrue(startCircuit.waitForExistence(timeout: 5))
    let circuitReady = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "isEnabled == true"),
      object: startCircuit
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [circuitReady], timeout: 15),
      .completed
    )
    if let expectedAccessIdentifier {
      XCTAssertTrue(
        element(expectedAccessIdentifier, in: app)
          .waitForExistence(timeout: 3)
      )
    }
    startCircuit.tap()

    XCTAssertTrue(element("whole-shuto-journey-review", in: app).waitForExistence(timeout: 8))

    if circuitID == "shuto.circuit.scenic-grand-tour" {
      let parkingStop = element("whole-shuto-route-destination", in: app)
      XCTAssertTrue(parkingStop.exists)
      XCTAssertTrue(parkingStop.label.contains("大黒PA"))
    }

    let startLiveDrive = app.buttons["whole-shuto-start-live-drive"]
    XCTAssertTrue(startLiveDrive.waitForExistence(timeout: 5))
    let liveReady = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "isEnabled == true"),
      object: startLiveDrive
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [liveReady], timeout: 15),
      .completed
    )
    XCTAssertEqual(startLiveDrive.value as? String, "AVAILABLE")
    XCTAssertFalse(
      element("whole-shuto-live-drive-blocker", in: app).exists
    )
  }

  func testWholeShutoInterfaceAndVoiceLanguagesRemainIndependent() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
    ]
    app.launchSilently()

    XCTAssertTrue(
      app.staticTexts["都心环状线 内环"]
        .waitForExistence(timeout: 5)
    )

    let settings = element("whole-shuto-settings", in: app)
    XCTAssertTrue(settings.waitForExistence(timeout: 5))
    settings.tap()
    XCTAssertTrue(
      element("whole-shuto-settings-form", in: app)
        .waitForExistence(timeout: 3)
    )

    element("whole-shuto-interface-language", in: app).tap()
    let englishInterface = element(
      "whole-shuto-interface-language-en",
      in: app
    )
    XCTAssertTrue(englishInterface.waitForExistence(timeout: 3))
    englishInterface.tap()

    let voiceLanguage = element(
      "whole-shuto-guidance-voice-language",
      in: app
    )
    XCTAssertTrue(voiceLanguage.waitForExistence(timeout: 3))
    voiceLanguage.tap()
    let chineseVoice = element(
      "whole-shuto-guidance-voice-language-zh-Hans",
      in: app
    )
    XCTAssertTrue(chineseVoice.waitForExistence(timeout: 3))
    chineseVoice.tap()

    let done = app.buttons["whole-shuto-settings-done"]
    XCTAssertTrue(done.waitForExistence(timeout: 3))
    done.tap()
    XCTAssertTrue(done.waitForNonExistence(timeout: 3))
    waitForLayoutSettlement()
    XCTAssertTrue(
      app.staticTexts["CHOOSE A ROUTE"]
        .waitForExistence(timeout: 3)
    )
    XCTAssertTrue(
      app.staticTexts["C1 Inner Circuit"]
        .waitForExistence(timeout: 3)
    )
    assertMapFirstPlanningLayout(in: app)

    let englishScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    englishScreenshot.name = "Whole Shuto English interface"
    englishScreenshot.lifetime = .keepAlways
    add(englishScreenshot)

    settings.tap()
    XCTAssertTrue(
      element("whole-shuto-settings-form", in: app)
        .waitForExistence(timeout: 3)
    )
    element("whole-shuto-interface-language", in: app).tap()
    let japaneseInterface = element(
      "whole-shuto-interface-language-ja-JP",
      in: app
    )
    XCTAssertTrue(japaneseInterface.waitForExistence(timeout: 3))
    japaneseInterface.tap()
    XCTAssertTrue(voiceLanguage.waitForExistence(timeout: 3))
    voiceLanguage.tap()
    XCTAssertTrue(chineseVoice.waitForExistence(timeout: 3))
    XCTAssertTrue(chineseVoice.isSelected)
    chineseVoice.tap()
    XCTAssertTrue(done.waitForExistence(timeout: 3))
    done.tap()
    XCTAssertTrue(done.waitForNonExistence(timeout: 3))
    waitForLayoutSettlement()

    XCTAssertTrue(
      app.staticTexts["ルートを選ぶ"]
        .waitForExistence(timeout: 3)
    )
    assertMapFirstPlanningLayout(in: app)
    let japaneseScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    japaneseScreenshot.name = "Whole Shuto Japanese interface"
    japaneseScreenshot.lifetime = .keepAlways
    add(japaneseScreenshot)
  }

  func testReleasedK7RouteAutomaticallySimulatesAcrossTheMap() {
    continueAfterFailure = false
    let app = launchProduct()
    let releaseID = "shutoko.product.k7-aoba-to-kohoku.2026-07-27"

    reveal("product-route-option-\(releaseID)", in: app).tap()
    XCTAssertTrue(
      element("product-geographic-map", in: app)
        .waitForExistence(timeout: 5)
    )

    let firstReleasedChoice = reveal(
      "released-route-choice-shutoko.choice.kohoku.k7-up-to-shared-exit-corridor",
      in: app
    )
    firstReleasedChoice.tap()
    let secondChoiceIdentifier =
      "released-route-choice-shutoko.choice.kohoku.shared-corridor-to-exit"
    XCTAssertTrue(
      element(secondChoiceIdentifier, in: app)
        .waitForExistence(timeout: 3),
      "The released editor did not advance after the first choice"
    )
    let secondReleasedChoice = reveal(
      secondChoiceIdentifier,
      in: app
    )
    secondReleasedChoice.tap()
    XCTAssertTrue(
      element("released-route-compile", in: app)
        .waitForExistence(timeout: 3),
      "The released editor did not complete after the second choice"
    )
    reveal("released-route-compile", in: app).tap()

    let journeyAction = element(
      "product-journey-primary-action",
      in: app
    )
    XCTAssertTrue(journeyAction.isEnabled)
    journeyAction.tap()
    XCTAssertEqual(
      element("product-journey-stage", in: app).value as? String,
      "REVIEW"
    )
    XCTAssertTrue(journeyAction.isEnabled)
    journeyAction.tap()

    XCTAssertTrue(
      element("product-drive-surface", in: app)
        .waitForExistence(timeout: 5)
    )
    XCTAssertEqual(
      element("product-map-drive", in: app).value as? String,
      "geographic"
    )

    let simulation = reveal("product-drive-simulation", in: app)
    let start = reveal("product-drive-start-simulation", in: app)
    XCTAssertTrue(start.isEnabled)
    start.tap()

    let junctionInset = element("product-junction-inset", in: app)
    XCTAssertTrue(
      junctionInset.waitForExistence(timeout: 12),
      "The K7 DecisionZone did not present a junction inset"
    )
    XCTAssertTrue(
      (junctionInset.value as? String)?.contains(
        "shutoko.decision-zone.kohoku.k7-up-shared-branch.v1"
      ) == true
    )
    waitForJunctionInsetAnimation()

    let junctionScreenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    junctionScreenshot.name = "Released K7 transient junction inset"
    junctionScreenshot.lifetime = .keepAlways
    add(junctionScreenshot)

    XCTAssertTrue(
      element("product-geographic-position-marker", in: app)
        .waitForExistence(timeout: 8)
    )
    XCTAssertTrue(
      waitForValuePrefix(
        "COMPLETED",
        on: simulation,
        timeout: 25
      )
    )
    XCTAssertEqual(
      element("product-drive-progress", in: app).value as? String,
      "5 of 5"
    )

    let screenshot = XCTAttachment(
      screenshot: XCUIScreen.main.screenshot()
    )
    screenshot.name = "Released K7 MapKit route simulation"
    screenshot.lifetime = .keepAlways
    add(screenshot)
  }

  func testHomeContinuesRestoredC2JourneyOnlyAfterExplicitResume() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = [
      "-PRODUCT-JOURNEY-C2-RESTORE-PREVIEW",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
    ]
    app.launchSilently()

    let route = reveal("product-route-option-c2-complete", in: app)
    XCTAssertEqual(route.value as? String, "RESTORABLE")
    route.tap()

    let navigation = element("c2-full-navigation", in: app)
    XCTAssertTrue(navigation.waitForExistence(timeout: 5))
    XCTAssertEqual(navigation.value as? String, "EXPRESSWAY")
    XCTAssertEqual(
      element("c2-navigation-suspended", in: app).value as? String,
      "APP_INACTIVE"
    )

    app.buttons["c2-navigation-play-pause"].tap()

    XCTAssertFalse(
      element("c2-navigation-suspended", in: app).exists
    )
  }

  func testSettingsKeepInterfaceAndGuidanceVoiceIndependent() {
    continueAfterFailure = false
    let app = launchProduct()

    element("product-journey-settings", in: app).tap()
    XCTAssertTrue(
      element("product-settings", in: app)
        .waitForExistence(timeout: 3)
    )

    let japaneseVoice = element(
      "product-settings-guidance-voice-ja-JP",
      in: app
    )
    XCTAssertTrue(japaneseVoice.isSelected)

    let englishInterface = element(
      "product-journey-interface-language-en",
      in: app
    )
    englishInterface.tap()

    XCTAssertTrue(englishInterface.isSelected)
    XCTAssertTrue(japaneseVoice.isSelected)
  }

  private func launchProduct() -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = [
      "-LEGACY-PRODUCT-JOURNEY",
      "-app.kaidoroutes.language.interface",
      "zh-Hans",
      "-app.kaidoroutes.language.guidance-voice",
      "ja-JP",
      "-app.kaidoroutes.map-projection.v2",
      "geographic",
    ]
    app.launchSilently()
    return app
  }

  // Offscreen pages exist in the accessibility tree. Choose the page in
  // the list and verify its center is visible before tapping the card.
  private func previewCircuit(_ id: String, in app: XCUIApplication) -> XCUIElement {
    let all = app.buttons["whole-shuto-all-routes"]
    XCTAssertTrue(all.waitForExistence(timeout: 5))
    all.tap()
    let row = app.buttons["whole-shuto-list-\(id)"]
    XCTAssertTrue(row.waitForExistence(timeout: 5))
    row.tap()
    let card = element("whole-shuto-circuit-option-\(id)", in: app)
    XCTAssertTrue(card.waitForExistence(timeout: 5))
    XCTAssertTrue(card.isHittable)
    XCTAssertTrue(app.frame.contains(CGPoint(x: card.frame.midX, y: card.frame.midY)))
    return card
  }

  private func element(
    _ identifier: String,
    in app: XCUIApplication
  ) -> XCUIElement {
    app.descendants(matching: .any)[identifier]
  }

  private func reveal(
    _ identifier: String,
    in app: XCUIApplication
  ) -> XCUIElement {
    let target = element(identifier, in: app)
    XCTAssertTrue(
      target.waitForExistence(timeout: 3),
      "\(identifier) did not exist"
    )
    for _ in 0..<12 {
      let center = CGPoint(
        x: target.frame.midX,
        y: target.frame.midY
      )
      let requiresOnScreenCenter = target.elementType == .button
      if target.isHittable,
        !requiresOnScreenCenter || app.frame.contains(center)
      {
        break
      }
      let driveSurface = element("product-drive-surface", in: app)
      let parkedScroll = app.scrollViews["product-journey-scroll"]
      if driveSurface.exists {
        let progress = element("product-drive-progress", in: app)
        if progress.exists {
          progress.coordinate(
            withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)
          ).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(
              withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)
            )
          )
        } else {
          app.swipeUp()
        }
      } else if parkedScroll.exists {
        parkedScroll.swipeUp()
      } else {
        app.swipeUp()
      }
    }
    XCTAssertTrue(target.isHittable, "\(identifier) did not become visible")
    if target.elementType == .button {
      let center = CGPoint(
        x: target.frame.midX,
        y: target.frame.midY
      )
      XCTAssertTrue(
        app.frame.contains(center),
        "\(identifier) did not expose an on-screen tap target"
      )
    }
    return target
  }

  private func revealInformationRow(
    _ identifier: String,
    in app: XCUIApplication
  ) -> XCUIElement {
    let target = element(identifier, in: app)
    for _ in 0..<8 where !target.exists || !target.isHittable {
      app.swipeUp()
    }
    XCTAssertTrue(target.exists, "\(identifier) did not exist")
    XCTAssertTrue(target.isHittable, "\(identifier) did not become visible")
    return target
  }

  private func returnWholeShutoToPlanning(in app: XCUIApplication) {
    let product = element("whole-shuto-product", in: app)
    XCTAssertTrue(product.waitForExistence(timeout: 5))
    switch product.value as? String {
    case "PLANNING":
      return
    case "REVIEW":
      reveal("whole-shuto-back-to-planning", in: app).tap()
    case "COMPLETED":
      reveal("whole-shuto-finish-journey", in: app).tap()
    case "SURFACE_ACCESS", "ENTRY_TRANSITION", "EXPRESSWAY",
      "EXIT_TRANSITION", "SURFACE_EGRESS":
      reveal("whole-shuto-end-journey", in: app).tap()
      let alert = app.alerts.firstMatch
      XCTAssertTrue(alert.waitForExistence(timeout: 3))
      let endPreview = alert.buttons["End preview"]
      XCTAssertTrue(endPreview.waitForExistence(timeout: 2))
      endPreview.tap()
    default:
      XCTFail("Whole-Shuto Release smoke started in an unknown phase")
      return
    }
    let planning = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", "PLANNING"),
      object: product
    )
    XCTAssertEqual(
      XCTWaiter.wait(for: [planning], timeout: 5),
      .completed,
      "Whole-Shuto Release smoke could not return to planning"
    )
  }

  private func waitForValuePrefix(
    _ prefix: String,
    on element: XCUIElement,
    timeout: TimeInterval
  ) -> Bool {
    let expectation = XCTNSPredicateExpectation(
      predicate: NSPredicate(
        format: "value BEGINSWITH %@",
        prefix
      ),
      object: element
    )
    return XCTWaiter.wait(
      for: [expectation],
      timeout: timeout
    ) == .completed
  }

  private func waitForJunctionInsetAnimation() {
    let expectation = XCTestExpectation(
      description: "Junction inset animation settled"
    )
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
      expectation.fulfill()
    }
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: 1),
      .completed
    )
  }

  /// Answers the location prompt that the step just taken raises. Each test
  /// here that reaches Core Location resets the app's authorization before
  /// launch, so the prompt is always its own and always appears. Left
  /// unanswered, it stays on screen into the next test, whose first tap
  /// XCTest's default interruption handler spends on "Don't Allow", and every
  /// later test inherits the denial. In CI runs 39529065567 and 39536115417
  /// the prompt came up after "start live drive" and the live-entry check
  /// could not find the product behind it.
  private func allowLocationWhenInUse() {
    let springboard = XCUIApplication(
      bundleIdentifier: "com.apple.springboard"
    )
    let alert = springboard.alerts.firstMatch
    XCTAssertTrue(
      alert.waitForExistence(timeout: 10),
      "The system location prompt did not appear"
    )
    let whenInUse = alert.buttons.matching(
      NSPredicate(
        format:
          "label CONTAINS[c] 'While Using' "
          + "OR label CONTAINS '使用中' "
          + "OR label CONTAINS '使用 App 时' "
          + "OR label CONTAINS '使用App时' "
          + "OR label CONTAINS '使用 App 期間'"
      )
    ).firstMatch
    XCTAssertTrue(
      whenInUse.waitForExistence(timeout: 2),
      "The system location prompt did not expose a When In Use action"
    )
    whenInUse.tap()
    XCTAssertTrue(
      alert.waitForNonExistence(timeout: 5),
      "The system location prompt stayed up after Allow While Using App"
    )
  }

  private func setTestLocation(latitude: Double, longitude: Double) {
    XCUIDevice.shared.location = XCUILocation(
      location: CLLocation(latitude: latitude, longitude: longitude)
    )
    addTeardownBlock {
      XCUIDevice.shared.location = nil
    }
  }

  private func waitForLayoutSettlement() {
    let expectation = XCTestExpectation(
      description: "Localized product layout settled"
    )
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
      expectation.fulfill()
    }
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: 1),
      .completed
    )
  }

  private func assertMapFirstPlanningLayout(
    in app: XCUIApplication,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let dock = element("whole-shuto-planning-dock", in: app)
    XCTAssertTrue(dock.exists, file: file, line: line)
    XCTAssertGreaterThanOrEqual(
      dock.frame.minY,
      app.frame.midY,
      "The planning dock must leave at least half of the screen for the network map.",
      file: file,
      line: line
    )
  }
}
