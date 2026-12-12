import AppIntents
import CoreLocation
import Foundation
import KaidoAppleAdapters
import KaidoDomain
import KaidoRouting
import KaidoSurfaceRouting
import SwiftUI

@main
struct KaidoRoutesApp: App {
  init() {
    WholeShutoNetworkCatalog.startLaunchDecode()
    KaidoDriveShortcuts.updateAppShortcutParameters()
    // The journey checkpoint moved to a file; a pre-launch value left here
    // would otherwise be loaded with the app's preferences on every launch.
    UserDefaults.standard.removeObject(
      forKey: "app.kaidoroutes.whole-shuto.journey-checkpoint"
    )
    #if DEBUG
      // UI tests share one app container, and a launch argument only
      // overrides what a launch reads: a preference or file one test writes
      // would otherwise decide what the next test sees.
      if ProcessInfo.processInfo.arguments.contains("-RESET-APP-STATE") {
        UserDefaults.standard.removePersistentDomain(
          forName: Bundle.main.bundleIdentifier!
        )
        do {
          if FileManager.default.fileExists(
            atPath: URL.applicationSupportDirectory.path
          ) {
            try FileManager.default.removeItem(
              at: URL.applicationSupportDirectory
            )
          }
        } catch {
          preconditionFailure("Failed to reset E2E app state: \(error)")
        }
      }
      if ProcessInfo.processInfo.arguments.contains(
        "-RESET-NAVIGATION-CHECKPOINT"
      ) {
        do {
          try FileNavigationSessionCheckpointStore.applicationSupport()
            .remove()
          try FileC2NavigationSimulationCheckpointStore.applicationSupport()
            .remove()
          try WholeShutoFileCheckpointStore().remove()
        } catch {
          preconditionFailure(
            "Failed to reset E2E navigation checkpoint: \(error)"
          )
        }
      }
      if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-CORRUPT-CHECKPOINT"
      ) {
        let url = WholeShutoFileCheckpointStore.defaultFileURL
        do {
          try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
          )
          try Data("not-a-checkpoint".utf8).write(to: url)
        } catch {
          preconditionFailure(
            "Failed to write E2E corrupt checkpoint: \(error)"
          )
        }
      }
    #endif
  }

  var body: some Scene {
    WindowGroup {
      #if DEBUG
        debugPreviewHost
          .environment(
            \.kaidoInterfaceLocale,
            debugInterfaceLocale
          )
      #else
        WholeShutoProductView()
      #endif
    }
  }

  #if DEBUG
    private var debugInterfaceLocale: KaidoReleaseLocale {
      let key = "app.kaidoroutes.language.interface"
      return UserDefaults.standard.string(forKey: key)
        .flatMap(KaidoReleaseLocale.init(rawValue:))
        ?? KaidoReleaseLocale.matchingPreferredLanguage(
          Locale.preferredLanguages
        )
    }

    /// Launch-argument preview and qualification hosts for the automated
    /// suites and internal review. They compile only into Debug builds —
    /// the distributed app is the product surface alone, so no internal
    /// fixture or review screen can be reached from a shipped binary.
    @ViewBuilder
    private var debugPreviewHost: some View {
      if ProcessInfo.processInfo.arguments.contains(
        "-ROUTE-ATLAS-ATTRIBUTION-PREVIEW"
      ) {
        RouteAtlasAttributionPreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-KR-U03-CORRIDOR-PREVIEW"
      ) {
        KR_U03CorridorPreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-KR-U09-ACCESSIBILITY-PREVIEW"
      ) {
        KR_U09AccessibilityPreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-PRODUCT-RUNTIME-PREVIEW"
      ) {
        ProductRuntimePreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-PHYSICAL-AUDIO-QUALIFICATION"
      ) {
        PhysicalAudioQualificationHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-INTERNAL-REVIEW-HOME"
      ) {
        RouteAtlasHomeView()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-PRODUCT-JOURNEY-REVIEW-PREVIEW"
      ) {
        KaidoProductJourneyView(
          model: .reviewPreview()
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-PRODUCT-JOURNEY-DEMO-PREVIEW"
      ) {
        KaidoProductJourneyView(
          model: .demoPreview()
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-PRODUCT-JOURNEY-C2-RESTORE-PREVIEW"
      ) {
        KaidoProductJourneyView(
          model: .demoPreview(),
          c2NavigationModel: .restoredPreview()
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-C2-NAVIGATION-REVIEW-PREVIEW"
      ) {
        C2NavigationDemoView(
          model: .preview(phase: .review)
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-C2-NAVIGATION-KASAI-PREVIEW"
      ) {
        C2NavigationDemoView(
          model: .preview(
            phase: .expressway,
            expresswayOccurrenceIndex: 9
          )
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-C2-NAVIGATION-OI-PREVIEW"
      ) {
        C2NavigationDemoView(
          model: .preview(
            phase: .expressway,
            expresswayOccurrenceIndex: 13
          )
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-C2-NAVIGATION-EGRESS-PREVIEW"
      ) {
        C2NavigationDemoView(
          model: .preview(phase: .surfaceEgress)
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-C2-FULL-NAVIGATION-DEMO"
      ) {
        C2NavigationDemoView(model: .preview())
      } else if ProcessInfo.processInfo.arguments.contains(
        "-C2-ROUTE-MAP-DEMO"
      ) {
        C2CompletedRouteDemoView()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-SEARCH-PREVIEW"
      ) {
        WholeShutoSearchPreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-CUSTOM-ROUTE-PREVIEW"
      ) {
        WholeShutoCustomRoutePreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-DYNAMIC-CUSTOM-ROUTE-PREVIEW"
      ) {
        WholeShutoDynamicCustomRoutePreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-SHIBUYA-GINZA-LIVE-ROUTE-PREVIEW"
      ) {
        WholeShutoDynamicCustomRoutePreviewHost(
          origin: ShutoCoordinate(
            latitude: 35.6580,
            longitude: 139.7016
          ),
          entryFacilityID: "shuto.ic.3.shibuya",
          exitFacilityID: "shuto.ic.c1.ginza"
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-ROUTE-2-LIVE-ROUTE-PREVIEW"
      ) {
        WholeShutoDynamicCustomRoutePreviewHost(
          origin: ShutoCoordinate(
            latitude: 35.6467,
            longitude: 139.7239
          ),
          entryFacilityID: "shuto.ic.2.tengenji",
          exitFacilityID: "shuto.ic.c1.ginza"
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-MEGURO-LIVE-ROUTE-PREVIEW"
      ) {
        WholeShutoDynamicCustomRoutePreviewHost(
          origin: ShutoCoordinate(
            latitude: 35.6365,
            longitude: 139.7177
          ),
          entryFacilityID: "shuto.ic.2.meguro",
          exitFacilityID: "shuto.ic.c1.ginza"
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-C1-ROUTE-4-LIVE-ROUTE-PREVIEW"
      ) {
        WholeShutoDynamicCustomRoutePreviewHost(
          origin: ShutoCoordinate(
            latitude: 35.6539,
            longitude: 139.7478
          ),
          entryFacilityID: "shuto.ic.c1.shibakouen",
          exitFacilityID: "shuto.ic.4.shinjuku"
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-HATSUDAI-C1-PREVIEW"
      ) {
        WholeShutoRecommendedLiveRoutePreviewHost(
          origin: ShutoCoordinate(
            latitude: 35.6798,
            longitude: 139.6862
          )
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-RECOMMENDED-LIVE-ROUTE-PREVIEW"
      ) {
        WholeShutoRecommendedLiveRoutePreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-LONG-ACCESS-LIVE-ROUTE-PREVIEW"
      ) {
        WholeShutoRecommendedLiveRoutePreviewHost(
          origin: ShutoCoordinate(
            latitude: 35.6979,
            longitude: 139.4139
          )
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-PLANNING-LOCATION-QUALIFICATION"
      ) {
        WholeShutoPlanningLocationQualificationHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-LOCATION-DENIED-PREVIEW"
      ) {
        WholeShutoLocationDeniedPreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-SURFACE-FAILURE-PREVIEW"
      ) {
        WholeShutoSurfaceFailurePreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-TRACK-MAP-PREVIEW"
      ) {
        WholeShutoTrackMapPreviewHost(startsNavigation: false)
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-TRACK-MAP-NAVIGATION-PREVIEW"
      ) {
        WholeShutoTrackMapPreviewHost(startsNavigation: true)
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-TRACK-MAP-LINEAR-PREVIEW"
      ) {
        WholeShutoLinearTrackMapPreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-NETWORK-BROWSE-PREVIEW"
      ) {
        WholeShutoNetworkBrowsePreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-ROUTE-PREVIEW"
      ) {
        WholeShutoProductPreviewHost(startsNavigation: false)
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-NAVIGATION-PREVIEW"
      ) {
        WholeShutoProductPreviewHost(startsNavigation: true)
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-ARRIVAL-PREVIEW"
      ) {
        WholeShutoArrivalPreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-JUNCTION-NAVIGATION-PREVIEW"
      ) {
        WholeShutoJunctionPreviewHost(
          movement: .oi,
          startsNavigation: true
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-KASAI-JUNCTION-NAVIGATION-PREVIEW"
      ) {
        WholeShutoJunctionPreviewHost(
          movement: .kasai,
          startsNavigation: true
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-SHINONOME-EASTBOUND-JUNCTION-NAVIGATION-PREVIEW"
      ) {
        WholeShutoJunctionPreviewHost(
          movement: .shinonomeEastbound,
          startsNavigation: true
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-SHINONOME-WESTBOUND-JUNCTION-NAVIGATION-PREVIEW"
      ) {
        WholeShutoJunctionPreviewHost(
          movement: .shinonomeWestbound,
          startsNavigation: true
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-TATSUMI-EASTBOUND-JUNCTION-NAVIGATION-PREVIEW"
      ) {
        WholeShutoJunctionPreviewHost(
          movement: .tatsumiEastbound,
          startsNavigation: true
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-TATSUMI-WESTBOUND-JUNCTION-NAVIGATION-PREVIEW"
      ) {
        WholeShutoJunctionPreviewHost(
          movement: .tatsumiWestbound,
          startsNavigation: true
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-JUNCTION-PREVIEW"
      ) {
        WholeShutoJunctionPreviewHost(
          movement: .oi,
          startsNavigation: false
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-WHOLE-SHUTO-KASAI-JUNCTION-PREVIEW"
      ) {
        WholeShutoJunctionPreviewHost(
          movement: .kasai,
          startsNavigation: false
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-LEGACY-PRODUCT-JOURNEY"
      ) {
        KaidoProductJourneyView()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-SAVED-ROUTE-LIBRARY-PREVIEW"
      ) {
        SavedRouteLibraryPreviewHost()
      } else if ProcessInfo.processInfo.arguments.contains(
        "-K7-OPERATIONAL-E2E"
      ) {
        KaidoProductJourneyView(
          model: KaidoProductJourneyModel(
            composition: .k7OperationalE2E()
          )
        )
      } else if ProcessInfo.processInfo.arguments.contains(
        "-K7-EXPIRED-INFORMATION-E2E"
      ) {
        KaidoProductJourneyView(
          model: KaidoProductJourneyModel(
            composition: .k7ExpiredInformationE2E()
          )
        )
      } else {
        WholeShutoProductView()
      }
    }
  #endif
}

extension ScenePhase {
  var productRuntimePhase: ProductNavigationRuntimeScenePhase {
    switch self {
    case .active:
      .active
    case .inactive:
      .inactive
    case .background:
      .background
    @unknown default:
      .inactive
    }
  }
}

/// Launch-argument preview and qualification hosts for the automated
/// suites and internal review. They compile only into Debug builds — the
/// distributed app is the product surface alone, so no internal fixture,
/// review screen, or route playback can be reached from a shipped binary.
#if DEBUG

private enum WholeShutoJunctionPreviewMovement {
  case kasai
  case oi
  case shinonomeEastbound
  case shinonomeWestbound
  case tatsumiEastbound
  case tatsumiWestbound
}

private struct WholeShutoCustomRoutePreviewHost: View {
  @StateObject private var model: WholeShutoProductModel
  @StateObject private var planningLocation:
    WholeShutoPlanningLocationController

  init() {
    let coordinate = ShutoCoordinate(
      latitude: 35.6586,
      longitude: 139.7454
    )
    let model = WholeShutoProductModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
      checkpointStore: nil
    )
    model.selectCurrentOrigin(coordinate)
    _model = StateObject(wrappedValue: model)
    _planningLocation = StateObject(
      wrappedValue: WholeShutoPlanningLocationController(
        previewSnapshot: WholeShutoPlanningLocationSnapshot(
          coordinate: coordinate,
          horizontalAccuracyMeters: 6,
          courseDegrees: nil,
          measuredAt: Date(timeIntervalSince1970: 0)
        )
      )
    )
  }

  var body: some View {
    WholeShutoProductView(
      model: model,
      planningLocation: planningLocation
    )
  }
}

private struct WholeShutoDynamicCustomRoutePreviewHost: View {
  @StateObject private var model: WholeShutoProductModel

  init(
    origin: ShutoCoordinate = ShutoCoordinate(
      latitude: 35.6812,
      longitude: 139.7671
    ),
    entryFacilityID: String = "shuto.ic.b.urayasu",
    exitFacilityID: String = "shuto.ic.9.fukudumi"
  ) {
    let model = WholeShutoForegroundReleaseFactory.makeModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
      checkpointStore: nil
    )
    model.selectCurrentOrigin(origin)
    model.prepareCustomRouteDraft()
    model.selectCustomEntry(facilityID: entryFacilityID)
    model.selectCustomExit(facilityID: exitFacilityID)
    precondition(model.applyCustomRoute())
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    WholeShutoProductView(model: model)
  }
}

private struct WholeShutoRecommendedLiveRoutePreviewHost: View {
  @StateObject private var model: WholeShutoProductModel
  @StateObject private var planningLocation: WholeShutoPlanningLocationController

  init(
    origin coordinate: ShutoCoordinate = ShutoCoordinate(
      latitude: 35.6812,
      longitude: 139.7671
    )
  ) {
    let model = WholeShutoForegroundReleaseFactory.makeModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
      checkpointStore: nil
    )
    model.selectCurrentOrigin(coordinate)
    _model = StateObject(wrappedValue: model)
    _planningLocation = StateObject(
      wrappedValue: WholeShutoPlanningLocationController(
        previewSnapshot: WholeShutoPlanningLocationSnapshot(
          coordinate: coordinate,
          horizontalAccuracyMeters: 6,
          courseDegrees: nil,
          measuredAt: Date(timeIntervalSince1970: 0)
        )
      )
    )
  }

  var body: some View {
    WholeShutoProductView(
      model: model,
      planningLocation: planningLocation
    )
  }
}

private struct WholeShutoPlanningLocationQualificationHost: View {
  @StateObject private var model = WholeShutoForegroundReleaseFactory.makeModel(
    surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
    checkpointStore: nil
  )
  @StateObject private var planningLocation =
    WholeShutoPlanningLocationController()

  var body: some View {
    WholeShutoProductView(
      model: model,
      planningLocation: planningLocation
    )
  }
}

/// Keep the stationary car measured even when a slow UI test spans the stale-fix window.
@MainActor
private final class PreviewStationaryLocationSource: ForegroundNavigationLocationSource {
  weak var delegate: (any ForegroundNavigationLocationSourceDelegate)?
  let authorizationStatus: CLAuthorizationStatus = .authorizedWhenInUse
  let accuracyAuthorization: CLAccuracyAuthorization = .fullAccuracy
  let supportsBackgroundNavigation = true
  private let coordinate: CLLocationCoordinate2D
  private var updates: Task<Void, Never>?

  init(latitude: Double, longitude: Double) {
    coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
  }

  func requestWhenInUseAuthorization() {}
  func setBackgroundNavigationEnabled(_ enabled: Bool) {}
  func stopUpdatingLocation() {
    updates?.cancel()
    updates = nil
  }

  func startUpdatingLocation() {
    guard updates == nil else { return }
    updates = Task { [weak self] in
      while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(1))
        guard !Task.isCancelled, let self else { return }
        self.deliverFix()
      }
    }
    // The first fix can synchronously finish a drive that starts at its destination.
    deliverFix()
  }

  private func deliverFix() {
    let fix = CLLocation(
      coordinate: coordinate, altitude: 0, horizontalAccuracy: 8, verticalAccuracy: 8,
      timestamp: Date())
    delegate?.foregroundNavigationLocationSource(self, didDeliver: [fix], receivedAt: Date())
  }
}

private struct WholeShutoSearchPreviewHost: View {
  @StateObject private var model: WholeShutoProductModel
  @StateObject private var planningLocation:
    WholeShutoPlanningLocationController
  @StateObject private var placeSearch: WholeShutoPlaceSearchController

  init() {
    let coordinate = WholeShutoSearchPreviewLocationProvider.coordinate
    let offersProviderRoutes = ProcessInfo.processInfo.arguments.contains("-WHOLE-SHUTO-PROVIDER-ROUTES")
    let model = WholeShutoProductModel(
      locationProvider: WholeShutoSearchPreviewLocationProvider(),
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(
        offersProviderRoutes: offersProviderRoutes),
      checkpointStore: nil,
      // The provider drive starts where the preview origin is, not wherever
      // the simulator's own location was last left.
      liveLocationSource: offersProviderRoutes
        ? PreviewStationaryLocationSource(latitude: coordinate.latitude, longitude: coordinate.longitude)
        : nil
    )
    _model = StateObject(wrappedValue: model)
    _planningLocation = StateObject(
      wrappedValue: WholeShutoPlanningLocationController(
        previewSnapshot: WholeShutoPlanningLocationSnapshot(
          coordinate: ShutoCoordinate(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude
          ),
          horizontalAccuracyMeters: 6,
          courseDegrees: nil,
          measuredAt: Date(timeIntervalSince1970: 0)
        )
      )
    )
    _placeSearch = StateObject(
      wrappedValue: WholeShutoPlaceSearchController(
        previewPlaces: [
          (
            WholeShutoPlaceSuggestion(
              id: "preview.tokyo-tower",
              title: "东京塔",
              subtitle: "东京都港区芝公园"
            ),
            WholeShutoPlace(
              title: "东京塔",
              coordinate: ShutoCoordinate(
                latitude: 35.658581,
                longitude: 139.745433
              )
            )
          ),
          (
            WholeShutoPlaceSuggestion(
              id: "preview.tokyo-station",
              title: "东京站",
              subtitle: "东京都千代田区丸之内"
            ),
            WholeShutoPlace(
              title: "东京站",
              coordinate: ShutoCoordinate(
                latitude: 35.681236,
                longitude: 139.767125
              )
            )
          ),
        ] + WholeShutoProductView.localSearchPlaces(in: model.database)
      )
    )
  }

  var body: some View {
    WholeShutoProductView(
      model: model,
      planningLocation: planningLocation,
      placeSearch: placeSearch
    )
  }
}

@MainActor
private final class WholeShutoSearchPreviewLocationProvider:
  C2NavigationCurrentLocationProviding
{
  nonisolated static let coordinate = SurfaceCoordinate(
    latitude: 35.681236,
    longitude: 139.767125
  )

  func currentCoordinate() async throws -> SurfaceCoordinate {
    Self.coordinate
  }
}

private struct WholeShutoLocationDeniedPreviewHost: View {
  @StateObject private var model: WholeShutoProductModel
  @StateObject private var planningLocation: WholeShutoPlanningLocationController
  @StateObject private var placeSearch: WholeShutoPlaceSearchController

  init() {
    // Offline legs: a preview never asks the live map provider for routes.
    let model = WholeShutoProductModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(), checkpointStore: nil)
    _model = StateObject(wrappedValue: model)
    _planningLocation = StateObject(
      wrappedValue: WholeShutoPlanningLocationController(
        previewState: .denied
      )
    )
    _placeSearch = StateObject(
      wrappedValue: WholeShutoPlaceSearchController(
        localPlaces: WholeShutoProductView.localSearchPlaces(
          in: model.database
        ),
        usesMapKit: false
      )
    )
  }

  var body: some View {
    WholeShutoProductView(
      model: model,
      planningLocation: planningLocation,
      placeSearch: placeSearch
    )
  }
}

private struct WholeShutoSurfaceFailurePreviewHost: View {
  @StateObject private var model: WholeShutoProductModel

  init() {
    let model = WholeShutoProductModel(
      surfaceRouteResolver: WholeShutoUnavailableSurfaceRouteResolver(),
      checkpointStore: nil
    )
    model.originQuery = "現在地"
    model.selectCurrentOrigin(
      WholeShutoProductModel.previewOrigin.coordinate
    )
    model.selectDestinationPreview(
      WholeShutoProductModel.previewDestination
    )
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    WholeShutoProductView(model: model)
      .task {
        guard model.phase == .planning, !model.isPlanning else { return }
        model.planJourney()
      }
  }
}

private struct WholeShutoUnavailableSurfaceRouteResolver:
  WholeShutoSurfaceRouteResolving,
  Sendable
{
  func route(
    from origin: ShutoCoordinate,
    to destination: ShutoCoordinate
  ) async -> WholeShutoSurfaceRoute? {
    nil
  }
}

private struct WholeShutoJunctionPreviewHost: View {
  @StateObject private var model: WholeShutoProductModel
  private let startsNavigation: Bool

  init(
    movement: WholeShutoJunctionPreviewMovement,
    startsNavigation: Bool
  ) {
    let model = WholeShutoProductModel(checkpointStore: nil)
    switch movement {
    case .kasai:
      model.prepareKasaiJunctionPreview(
        startsNavigation: startsNavigation
      )
    case .oi:
      model.prepareJunctionPreview(startsNavigation: startsNavigation)
    case .shinonomeEastbound:
      model.prepareShinonomeEastboundJunctionPreview(
        startsNavigation: startsNavigation
      )
    case .shinonomeWestbound:
      model.prepareShinonomeWestboundJunctionPreview(
        startsNavigation: startsNavigation
      )
    case .tatsumiEastbound:
      model.prepareTatsumiEastboundJunctionPreview(
        startsNavigation: startsNavigation
      )
    case .tatsumiWestbound:
      model.prepareTatsumiWestboundJunctionPreview(
        startsNavigation: startsNavigation
      )
    }
    self.startsNavigation = startsNavigation
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    WholeShutoProductView(model: model)
      .task {
        guard startsNavigation else { return }
        await model.advanceSimulationToJunctionPreview()
      }
  }
}

private struct WholeShutoNetworkBrowsePreviewHost: View {
  @StateObject private var model: WholeShutoProductModel

  init() {
    let model = WholeShutoProductModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
      checkpointStore: nil
    )
    // No selection: the whole-network browse diagram is the network mode.
    model.mapMode = .network
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    WholeShutoProductView(model: model)
  }
}

private struct WholeShutoLinearTrackMapPreviewHost: View {
  @StateObject private var model: WholeShutoProductModel

  init() {
    let model = WholeShutoProductModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
      checkpointStore: nil
    )
    // Tokyo-to-Yokohama linear journey on the corridor-side track map.
    model.preparePreviewJourney()
    model.mapMode = .network
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    WholeShutoProductView(model: model)
  }
}

private struct WholeShutoTrackMapPreviewHost: View {
  @Environment(\.scenePhase) private var scenePhase
  @StateObject private var model: WholeShutoProductModel
  private let startsNavigation: Bool

  init(startsNavigation: Bool) {
    let model = WholeShutoProductModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
      checkpointStore: nil
    )
    // Circuit review near Hatsudai with the track map presentation active.
    model.selectCurrentOrigin(
      ShutoCoordinate(latitude: 35.6798, longitude: 139.6862)
    )
    model.selectCircuit(.c2InnerWithBayshore)
    model.selectCircuitLaps(2)
    // Pairing derivation is asynchronous; the journey starts on resolution.
    model.startCircuitJourneyWhenPaired()
    model.mapMode = .network
    self.startsNavigation = startsNavigation
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    WholeShutoProductView(model: model)
      .task(id: scenePhase) {
        guard startsNavigation, scenePhase == .active else { return }
        // The derived pairing lands asynchronously before review opens.
        for _ in 0..<200 where model.phase != .review {
          try? await Task.sleep(nanoseconds: 50_000_000)
        }
        guard model.phase == .review else { return }
        model.startNavigationSimulation()
        model.mapMode = .network
      }
  }
}

private struct WholeShutoProductPreviewHost: View {
  @Environment(\.scenePhase) private var scenePhase
  @StateObject private var model: WholeShutoProductModel
  private let startsNavigation: Bool

  init(startsNavigation: Bool) {
    let model = WholeShutoProductModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
      checkpointStore: nil
    )
    model.preparePreviewJourney()
    self.startsNavigation = startsNavigation
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    WholeShutoProductView(model: model)
      .task(id: scenePhase) {
        guard
          startsNavigation,
          scenePhase == .active,
          model.phase == .review
        else {
          return
        }
        await Task.yield()
        // A held replay stays at the start of the surface leg until the
        // test plays it, so how long the app takes to launch cannot decide
        // which leg the test finds.
        model.startNavigationSimulation(
          autoplay: !ProcessInfo.processInfo.arguments.contains(
            "-HOLD-NAVIGATION-REPLAY"
          )
        )
      }
  }
}

private struct WholeShutoArrivalPreviewHost: View {
  @StateObject private var model: WholeShutoProductModel

  init() {
    let model = WholeShutoProductModel(
      surfaceRouteResolver: WholeShutoPreviewSurfaceRouteResolver(),
      checkpointStore: nil
    )
    model.prepareCompletedJourneyPreview()
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    WholeShutoProductView(model: model)
  }
}

private struct SavedRouteLibraryPreviewHost: View {
  @StateObject private var model: KaidoProductJourneyModel

  init() {
    let store = PreviewSavedRouteLibraryStore()
    let composition = KaidoRoutesAppModel(
      savedRouteStore: store
    )
    let model = KaidoProductJourneyModel(
      composition: composition
    )
    composition.routeEditor.select(
      choiceID: "preview.synthetic.choice.early-exit"
    )
    composition.routeEditor.compile()
    model.go(to: .review)
    _model = StateObject(wrappedValue: model)
  }

  var body: some View {
    KaidoProductJourneyView(model: model)
  }
}

@MainActor
private final class PreviewSavedRouteLibraryStore:
  SavedRouteLibraryStoring
{
  private var library: SavedRouteLibraryDocument?

  func load() throws -> SavedRouteLibraryDocument? {
    library
  }

  func save(_ library: SavedRouteLibraryDocument) throws {
    self.library = library
  }
}

private struct ProductRuntimePreviewHost: View {
  @StateObject private var model: SyntheticProductRuntimeModel

  init() {
    let initialModel: SyntheticProductRuntimeModel
    do {
      initialModel = try SyntheticProductRuntimeModel()
    } catch {
      preconditionFailure("Invalid synthetic product runtime fixture: \(error)")
    }
    _model = StateObject(wrappedValue: initialModel)
  }

  var body: some View {
    ScrollView {
      SyntheticProductRuntimePanel(model: model)
        .padding(18)
    }
    .background(KaidoTheme.asphalt.ignoresSafeArea())
    .accessibilityIdentifier("product-runtime-preview")
  }
}

private struct KR_U03CorridorPreviewHost: View {
  @StateObject private var model: ParkedRouteEditorModel

  init() {
    let initialModel: ParkedRouteEditorModel
    do {
      initialModel = try ParkedRouteEditorModel()
    } catch {
      preconditionFailure("Invalid KR-U03 corridor fixture: \(error)")
    }
    _model = StateObject(wrappedValue: initialModel)
  }

  var body: some View {
    ScrollView {
      ParkedRouteEditorPanel(model: model)
        .padding(18)
    }
    .background(KaidoTheme.asphalt.ignoresSafeArea())
    .accessibilityIdentifier("kr-u03-corridor-preview")
  }
}

private struct KR_U09AccessibilityPreviewHost: View {
  @StateObject private var model: SyntheticDrivingPreviewModel

  init() {
    let initialModel: SyntheticDrivingPreviewModel
    do {
      initialModel = try SyntheticDrivingPreviewModel(
        initialCase: .reviewedJunctionHandoff
      )
    } catch {
      preconditionFailure("Invalid KR-U09 accessibility fixture: \(error)")
    }
    _model = StateObject(wrappedValue: initialModel)
  }

  var body: some View {
    ScrollView {
      SyntheticDrivingPreviewPanel(model: model)
        .padding(18)
    }
    .background(KaidoTheme.asphalt.ignoresSafeArea())
    .accessibilityIdentifier("kr-u09-accessibility-preview")
  }
}

#endif
