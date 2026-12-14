import Foundation

public struct SurfaceCoordinate: Codable, Equatable, Sendable {
  public let latitude: Double
  public let longitude: Double

  public init(latitude: Double, longitude: Double) {
    self.latitude = latitude
    self.longitude = longitude
  }

  public var isValid: Bool {
    (-90...90).contains(latitude) && (-180...180).contains(longitude)
  }
}

public struct DirectedApproachAnchor: Codable, Equatable, Sendable {
  public let id: String
  public let coordinate: SurfaceCoordinate
  public let directedSurfaceEdgeID: String
  public let expectedBearingDegrees: Double
  public let bearingToleranceDegrees: Double
  public let maxTerminalDistanceMeters: Double

  public init(
    id: String,
    coordinate: SurfaceCoordinate,
    directedSurfaceEdgeID: String,
    expectedBearingDegrees: Double,
    bearingToleranceDegrees: Double,
    maxTerminalDistanceMeters: Double
  ) {
    self.id = id
    self.coordinate = coordinate
    self.directedSurfaceEdgeID = directedSurfaceEdgeID
    self.expectedBearingDegrees = expectedBearingDegrees
    self.bearingToleranceDegrees = bearingToleranceDegrees
    self.maxTerminalDistanceMeters = maxTerminalDistanceMeters
  }

  private enum CodingKeys: String, CodingKey {
    case id = "anchor_id"
    case coordinate
    case directedSurfaceEdgeID = "directed_surface_edge_id"
    case expectedBearingDegrees = "expected_bearing_degrees"
    case bearingToleranceDegrees = "bearing_tolerance_degrees"
    case maxTerminalDistanceMeters = "max_terminal_distance_meters"
  }
}

public struct SurfaceRoutePreferences: Codable, Equatable, Sendable {
  public let avoidHighways: Bool
  public let avoidTolls: Bool
  public let requestAlternatives: Bool

  public init(
    avoidHighways: Bool = true,
    avoidTolls: Bool = true,
    requestAlternatives: Bool = true
  ) {
    self.avoidHighways = avoidHighways
    self.avoidTolls = avoidTolls
    self.requestAlternatives = requestAlternatives
  }

  private enum CodingKeys: String, CodingKey {
    case avoidHighways = "avoid_highways"
    case avoidTolls = "avoid_tolls"
    case requestAlternatives = "request_alternatives"
  }
}

public struct SurfaceRouteRequest: Codable, Equatable, Sendable {
  public let id: String
  public let originID: String
  public let origin: SurfaceCoordinate
  public let entranceFacilityID: String
  public let selectedJoinOccurrenceID: String
  public let destinationAnchor: DirectedApproachAnchor
  public let preferences: SurfaceRoutePreferences

  public init(
    id: String,
    originID: String,
    origin: SurfaceCoordinate,
    entranceFacilityID: String,
    selectedJoinOccurrenceID: String,
    destinationAnchor: DirectedApproachAnchor,
    preferences: SurfaceRoutePreferences = SurfaceRoutePreferences()
  ) {
    self.id = id
    self.originID = originID
    self.origin = origin
    self.entranceFacilityID = entranceFacilityID
    self.selectedJoinOccurrenceID = selectedJoinOccurrenceID
    self.destinationAnchor = destinationAnchor
    self.preferences = preferences
  }

  private enum CodingKeys: String, CodingKey {
    case id = "request_id"
    case originID = "origin_id"
    case origin
    case entranceFacilityID = "entrance_facility_id"
    case selectedJoinOccurrenceID = "selected_join_occurrence_id"
    case destinationAnchor = "destination_anchor"
    case preferences
  }
}

public enum SurfaceApproachPolicyIssue: String, Equatable, Sendable {
  case invalidIdentity = "INVALID_SURFACE_APPROACH_POLICY_IDENTITY"
  case invalidDestinationAnchor = "INVALID_SURFACE_APPROACH_DESTINATION_ANCHOR"
  case invalidAllowedJoinOccurrences = "INVALID_SURFACE_APPROACH_ALLOWED_JOIN_OCCURRENCES"
  case invalidEntryTransition = "INVALID_SURFACE_APPROACH_ENTRY_TRANSITION"
  case invalidCompatibleExits = "INVALID_SURFACE_APPROACH_COMPATIBLE_EXITS"
  case invalidProhibitions = "INVALID_SURFACE_APPROACH_PROHIBITIONS"
}

/// Release-authorable constraints for one exact directional surface approach.
///
/// This value contains no provider result and grants no RoutePlan authority.
/// A consumer must still evaluate a candidate against every hard gate.
public struct SurfaceApproachPolicy: Codable, Equatable, Sendable {
  public let networkSnapshotID: String
  public let entranceFacilityID: String
  public let allowedJoinOccurrenceIDs: [String]
  public let destinationAnchor: DirectedApproachAnchor
  public let entryTransitionDirectedEdgeIDs: [String]
  public let compatibleExitFacilityIDs: [String]
  public let forbiddenEarlyExpresswayEdgeIDs: [String]
  public let forbiddenTollDomainIDs: [String]

  public init(
    networkSnapshotID: String,
    entranceFacilityID: String,
    allowedJoinOccurrenceIDs: [String],
    destinationAnchor: DirectedApproachAnchor,
    entryTransitionDirectedEdgeIDs: [String],
    compatibleExitFacilityIDs: [String],
    forbiddenEarlyExpresswayEdgeIDs: [String],
    forbiddenTollDomainIDs: [String]
  ) {
    self.networkSnapshotID = networkSnapshotID
    self.entranceFacilityID = entranceFacilityID
    self.allowedJoinOccurrenceIDs = allowedJoinOccurrenceIDs
    self.destinationAnchor = destinationAnchor
    self.entryTransitionDirectedEdgeIDs = entryTransitionDirectedEdgeIDs
    self.compatibleExitFacilityIDs = compatibleExitFacilityIDs
    self.forbiddenEarlyExpresswayEdgeIDs = forbiddenEarlyExpresswayEdgeIDs
    self.forbiddenTollDomainIDs = forbiddenTollDomainIDs
  }

  public var validationIssues: [SurfaceApproachPolicyIssue] {
    var issues: [SurfaceApproachPolicyIssue] = []
    if normalized(networkSnapshotID).isEmpty || normalized(entranceFacilityID).isEmpty {
      issues.append(.invalidIdentity)
    }
    if normalized(destinationAnchor.id).isEmpty
      || !destinationAnchor.coordinate.isValid
      || normalized(destinationAnchor.directedSurfaceEdgeID).isEmpty
      || !destinationAnchor.expectedBearingDegrees.isFinite
      || !(0..<360).contains(destinationAnchor.expectedBearingDegrees)
      || !destinationAnchor.bearingToleranceDegrees.isFinite
      || !(0...180).contains(destinationAnchor.bearingToleranceDegrees)
      || !destinationAnchor.maxTerminalDistanceMeters.isFinite
      || destinationAnchor.maxTerminalDistanceMeters < 0
    {
      issues.append(.invalidDestinationAnchor)
    }
    if invalidUniqueIDs(allowedJoinOccurrenceIDs, allowEmpty: false) {
      issues.append(.invalidAllowedJoinOccurrences)
    }
    if invalidUniqueIDs(entryTransitionDirectedEdgeIDs, allowEmpty: false) {
      issues.append(.invalidEntryTransition)
    }
    if invalidUniqueIDs(compatibleExitFacilityIDs, allowEmpty: false) {
      issues.append(.invalidCompatibleExits)
    }
    if invalidUniqueIDs(forbiddenEarlyExpresswayEdgeIDs, allowEmpty: true)
      || invalidUniqueIDs(forbiddenTollDomainIDs, allowEmpty: true)
    {
      issues.append(.invalidProhibitions)
    }
    return issues
  }

  private enum CodingKeys: String, CodingKey {
    case networkSnapshotID = "network_snapshot_id"
    case entranceFacilityID = "entrance_facility_id"
    case allowedJoinOccurrenceIDs = "allowed_join_occurrence_ids"
    case destinationAnchor = "destination_anchor"
    case entryTransitionDirectedEdgeIDs = "entry_transition_directed_edge_ids"
    case compatibleExitFacilityIDs = "compatible_exit_facility_ids"
    case forbiddenEarlyExpresswayEdgeIDs = "forbidden_early_expressway_edge_ids"
    case forbiddenTollDomainIDs = "forbidden_toll_domain_ids"
  }

  private func invalidUniqueIDs(_ ids: [String], allowEmpty: Bool) -> Bool {
    (!allowEmpty && ids.isEmpty)
      || ids.contains(where: { normalized($0).isEmpty })
      || Set(ids).count != ids.count
  }

  private func normalized(_ value: String) -> String {
    value.trimmingCharacters(in: .whitespacesAndNewlines)
  }
}

public struct SurfaceRouteStep: Codable, Equatable, Sendable {
  public let id: String
  public let instruction: String
  public let notice: String?
  public let distanceMeters: Double

  public init(
    id: String,
    instruction: String,
    notice: String? = nil,
    distanceMeters: Double
  ) {
    self.id = id
    self.instruction = instruction
    self.notice = notice
    self.distanceMeters = distanceMeters
  }

  private enum CodingKeys: String, CodingKey {
    case id = "step_id"
    case instruction
    case notice
    case distanceMeters = "distance_meters"
  }
}

/// A provider-selected path translated onto the exact Kaido graph snapshot.
///
/// Adapters must omit this value unless their complete selected path can be
/// mapped to Kaido directed edge IDs from the same network snapshot. Provider
/// hints, maneuver names, or a second engine rematching an opaque polyline are
/// not selected-path evidence.
public struct SurfaceSelectedPathEvidence: Codable, Equatable, Sendable {
  public let networkSnapshotID: String
  public let providerDatasetID: String
  public let directedEdgeIDs: [String]

  public init(
    networkSnapshotID: String,
    providerDatasetID: String,
    directedEdgeIDs: [String]
  ) {
    self.networkSnapshotID = networkSnapshotID
    self.providerDatasetID = providerDatasetID
    self.directedEdgeIDs = directedEdgeIDs
  }

  private enum CodingKeys: String, CodingKey {
    case networkSnapshotID = "network_snapshot_id"
    case providerDatasetID = "provider_dataset_id"
    case directedEdgeIDs = "directed_edge_ids"
  }
}

public struct SurfaceRouteCandidate: Codable, Equatable, Sendable {
  public let id: String
  public let providerID: String
  public let coordinates: [SurfaceCoordinate]
  public let steps: [SurfaceRouteStep]
  public let distanceMeters: Double
  public let expectedTravelTimeSeconds: Double
  public let hasHighways: Bool?
  public let hasTolls: Bool?
  public let advisoryNotices: [String]
  public let selectedPathEvidence: SurfaceSelectedPathEvidence?

  public init(
    id: String,
    providerID: String,
    coordinates: [SurfaceCoordinate],
    steps: [SurfaceRouteStep],
    distanceMeters: Double,
    expectedTravelTimeSeconds: Double,
    hasHighways: Bool? = nil,
    hasTolls: Bool? = nil,
    advisoryNotices: [String] = [],
    selectedPathEvidence: SurfaceSelectedPathEvidence? = nil
  ) {
    self.id = id
    self.providerID = providerID
    self.coordinates = coordinates
    self.steps = steps
    self.distanceMeters = distanceMeters
    self.expectedTravelTimeSeconds = expectedTravelTimeSeconds
    self.hasHighways = hasHighways
    self.hasTolls = hasTolls
    self.advisoryNotices = advisoryNotices
    self.selectedPathEvidence = selectedPathEvidence
  }

  func withSelectedPathEvidence(_ evidence: SurfaceSelectedPathEvidence) -> SurfaceRouteCandidate {
    SurfaceRouteCandidate(
      id: id,
      providerID: providerID,
      coordinates: coordinates,
      steps: steps,
      distanceMeters: distanceMeters,
      expectedTravelTimeSeconds: expectedTravelTimeSeconds,
      hasHighways: hasHighways,
      hasTolls: hasTolls,
      advisoryNotices: advisoryNotices,
      selectedPathEvidence: evidence
    )
  }

  private enum CodingKeys: String, CodingKey {
    case id = "candidate_id"
    case providerID = "provider_id"
    case coordinates
    case steps
    case distanceMeters = "distance_meters"
    case expectedTravelTimeSeconds = "expected_travel_time_seconds"
    case hasHighways = "has_highways"
    case hasTolls = "has_tolls"
    case advisoryNotices = "advisory_notices"
    case selectedPathEvidence = "selected_path_evidence"
  }
}

public enum ProviderDataReviewStatus: String, Codable, Sendable {
  case reviewRequired = "REVIEW_REQUIRED"
  case scalarRetentionReviewed = "SCALAR_RETENTION_REVIEWED"
  case derivedFixtureReviewed = "DERIVED_FIXTURE_REVIEWED"
}

public struct SurfaceRouteProviderMetadata: Codable, Equatable, Sendable {
  public let id: String
  public let adapterVersion: String
  public let providerVersion: String?
  public let dataReviewStatus: ProviderDataReviewStatus

  public init(
    id: String,
    adapterVersion: String,
    providerVersion: String? = nil,
    dataReviewStatus: ProviderDataReviewStatus
  ) {
    self.id = id
    self.adapterVersion = adapterVersion
    self.providerVersion = providerVersion
    self.dataReviewStatus = dataReviewStatus
  }

  private enum CodingKeys: String, CodingKey {
    case id = "provider_id"
    case adapterVersion = "adapter_version"
    case providerVersion = "provider_version"
    case dataReviewStatus = "data_review_status"
  }
}

public enum SurfaceRouteProviderReleaseIdentityIssue: String, Equatable, Sendable {
  case invalidIdentity = "INVALID_SURFACE_PROVIDER_RELEASE_IDENTITY"
  case wrongManifestProfile = "SURFACE_PROVIDER_MANIFEST_NOT_RELEASE_CANDIDATE"
  case wrongManifestIntendedUse = "SURFACE_PROVIDER_BUILD_NOT_RELEASE_CANDIDATE"
}

/// Exact provider/build identity admitted by one released surface definition.
///
/// Concrete self-hosted providers derive this value from the manifest and
/// configuration that passed their initialization gate. Product composition
/// compares the complete value instead of accepting one caller-selected
/// expected-provider string.
public struct SurfaceRouteProviderReleaseIdentity: Codable, Equatable, Sendable {
  public let providerID: String
  public let adapterVersion: String
  public let providerVersion: String
  public let networkSnapshotID: String
  public let providerDatasetID: String
  public let buildManifestID: String
  public let engineBuildID: String
  public let manifestValidationProfile: SurfaceRoutingManifestValidationProfile
  public let manifestIntendedUse: SurfaceRoutingBuildIntendedUse
  public let dataReviewStatus: ProviderDataReviewStatus

  package init(
    providerID: String,
    adapterVersion: String,
    providerVersion: String,
    networkSnapshotID: String,
    providerDatasetID: String,
    buildManifestID: String,
    engineBuildID: String,
    manifestValidationProfile: SurfaceRoutingManifestValidationProfile,
    manifestIntendedUse: SurfaceRoutingBuildIntendedUse,
    dataReviewStatus: ProviderDataReviewStatus
  ) {
    self.providerID = providerID
    self.adapterVersion = adapterVersion
    self.providerVersion = providerVersion
    self.networkSnapshotID = networkSnapshotID
    self.providerDatasetID = providerDatasetID
    self.buildManifestID = buildManifestID
    self.engineBuildID = engineBuildID
    self.manifestValidationProfile = manifestValidationProfile
    self.manifestIntendedUse = manifestIntendedUse
    self.dataReviewStatus = dataReviewStatus
  }

  public var validationIssues: [SurfaceRouteProviderReleaseIdentityIssue] {
    var issues: [SurfaceRouteProviderReleaseIdentityIssue] = []
    if [
      providerID,
      adapterVersion,
      providerVersion,
      networkSnapshotID,
      providerDatasetID,
      buildManifestID,
      engineBuildID,
    ].contains(where: { normalized($0).isEmpty }) {
      issues.append(.invalidIdentity)
    }
    if manifestValidationProfile != .releaseCandidate {
      issues.append(.wrongManifestProfile)
    }
    if manifestIntendedUse != .releaseCandidate {
      issues.append(.wrongManifestIntendedUse)
    }
    return issues
  }

  private enum CodingKeys: String, CodingKey {
    case providerID = "provider_id"
    case adapterVersion = "adapter_version"
    case providerVersion = "provider_version"
    case networkSnapshotID = "network_snapshot_id"
    case providerDatasetID = "provider_dataset_id"
    case buildManifestID = "build_manifest_id"
    case engineBuildID = "engine_build_id"
    case manifestValidationProfile = "manifest_validation_profile"
    case manifestIntendedUse = "manifest_intended_use"
    case dataReviewStatus = "data_review_status"
  }

  private func normalized(_ value: String) -> String {
    value.trimmingCharacters(in: .whitespacesAndNewlines)
  }
}

public struct SurfaceProviderFailure: Codable, Equatable, Sendable {
  public enum Kind: String, Codable, Sendable {
    case noRoute = "NO_ROUTE"
    case network = "NETWORK"
    case throttled = "THROTTLED"
    case server = "SERVER"
    case cancelled = "CANCELLED"
    case invalidRequest = "INVALID_REQUEST"
    case unknown = "UNKNOWN"
  }

  public let kind: Kind
  public let providerErrorCode: String?
  public let message: String?

  public init(
    kind: Kind,
    providerErrorCode: String? = nil,
    message: String? = nil
  ) {
    self.kind = kind
    self.providerErrorCode = providerErrorCode
    self.message = message
  }

  private enum CodingKeys: String, CodingKey {
    case kind
    case providerErrorCode = "provider_error_code"
    case message
  }
}

public enum SurfaceProviderResponse: Equatable, Sendable {
  case success([SurfaceRouteCandidate])
  case failure(SurfaceProviderFailure)
}

public protocol SurfaceRouteProvider: Sendable {
  var metadata: SurfaceRouteProviderMetadata { get }

  func routes(for request: SurfaceRouteRequest) async -> SurfaceProviderResponse
}

/// A surface provider whose runtime identity was derived from one validated
/// release-candidate build manifest.
public protocol ReleaseBoundSurfaceRouteProvider: SurfaceRouteProvider {
  var releaseIdentity: SurfaceRouteProviderReleaseIdentity { get }
}
