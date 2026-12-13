# iOS navigation architecture direction

**Status:** accepted and implemented for the platform-light core and default
whole-Shuto iPhone journey. The App loads the dated 2026-08-04 directed graph
with 26 route entries, 152 IC names, 39 JCTs, and 19 PAs. The whole-network
browse map marks classic places with licensed photographs and names a
curated PA set at the default frame, then names those places and every
bundled PA once pinched in. Its route-first home
offers named experiences, automatic direction-valid entrance/exit pairing,
1–9 laps for loops, and exact custom routes before the optional destination.
Destination search and the journey-ending editor use an explicit Search action
(or keyboard Search), followed by a choice of place and address. Only the chosen
place's coordinate can be confirmed; unselected text never chooses the first
result automatically. Bundled ICs and PAs remain locally searchable, while Apple
MapKit supplies online place results. Empty results and service failures are
visible; editing the query invalidates the choice and any pending old results.
Location updates do not reset the search list or dismiss the ending editor's results.
Automatic circuit pairing runs the reachability gates on the nearest bounded
radial candidates plus every direction-valid member-route entrance, and ranks
the survivors by the time to reach the course: the straight line from the origin
to the ramp at the ~27 km/h surface-access reference plus, at the 54 km/h
expressway reference, the approach and entry the plan drives before its first
lap or tour pass. A loop's exit is the lowest tariff band among the exits
reached within 3 km of the soonest exit after the final lap, ties going to the
earlier forward exit; a tour keeps its soonest course exit. A loop whose
journey returns to the origin is paired by `returnTripCircuitPairings`
instead: the three gated entrances nearest by straight line, less any whose
approach exceeds twice the straight line to the course's nearest own ramp plus
1 km, each with the lowest band among the exits whose tail is at most its
approach plus 3 km and at most 3 km on the course (ties to the exit nearer
the origin, then the shorter tail; the soonest-exit rule when none
qualifies), the lowest band of the three first. `planCircuit` and the exit
tails end a loop's final lap at a branch back onto the approach's radial that
leaves the lap within 900 m of its merge (`finalLapReturnGapMeters`); every
other lap closes at the merge, and the last lap boundary marks where the tail
begins. Release coverage
plays no part in the ranking. A circuit plan stays on a carriageway when a
link beside it rejoins within 10 m of the carriageway's length: at 箱崎JCT and
芝浦JCT a link a metre shorter carries no released guidance, and a driver who
kept to the carriageway looked off the plan. A saved route or restored drive
re-plans its circuit and must match the stored plan exactly, so a plan stored
before that tie-break is re-planned without it. Pairing labels access beyond 16 km as long,
and lets the surface adapter decide whether that exact ramp is drivable instead
of rejecting it by straight-line distance.
The selected Kaido-owned `RoutePlan` then drives review, live navigation (and,
in Debug builds, a labeled replay) of
bounded surface legs, entry, expressway progress, exit, egress, finish, and
checkpoint reconstruction. A plannable direction-valid facility route compiles
into one exact foreground release when every junction decision on it is one of
the 163 released movement bindings; a route through the two unreviewed 本牧JCT
movements, such as Bayshore westbound from Daikoku-futo to Isogo, cannot.
Malformed, mismatched, or incomplete plans remain fail-closed with their
precise release blocker.

`ShutoNetworkDatabase` preserves graph bounds, explicit limitations, official
catalog and facility-review hashes, and OSM source/licence metadata rather than
discarding those fields at decode. `ShutoPlannedRouteRuntimeCompiler` validates
the selected facilities, graph edges, occurrence order, geometry, distance,
and snapshot, then compiles the route-aware matcher corridor, DecisionZones,
reviewed guidance, and graph-derived recovery candidates. Recovery derivation
runs independently for each alternative outgoing edge and binds the candidate
to both the RoutePlan divergence occurrence and the observed directed edge;
runtime selection refuses a candidate authored for a different branch. Because
the graph is a planning candidate, compiler output marks those paths unreleased.
The foreground product release builder may explicitly promote one exact
in-domain candidate into the release-bound runtime policy, and only one whose
every junction decision after the wrong turn is a released movement binding
and which never leaves the expressway by an exit ramp; all other deviations
become unavailable/route-interrupted instead of executing an unreviewed
movement. The compiler also emits a deterministic
`ShutoRouteLiveReleaseCoverage` report for every graph decision and recovery
branch. Known JCT decisions are counted separately from non-JCT graph
divergences such as directional exit splits, so missing JCT guidance is not
conflated with missing surface re-entry recovery. The report classifies missing
release work by intent: a wrong expressway branch, an early surface exit, a missed
selected exit, or a branch whose first mainline is unavailable. For the bundled
C1 inner route (Shibakoen to Shiodome, one lap) this yields six expressway
branches, eight surface exits, and one missed exit; four of those branches —
two expressway branches, one surface exit, and the missed exit — have graph
rejoin candidates, while none of those candidates is released. The report grants no authority. Every result
carries a deterministic `ShutoRuntimeAssetIdentity`: the
network-artifact SHA-256 covers
the complete canonical decoded database, while the route-runtime SHA-256 binds
the exact `RoutePlan` and all route-local runtime inputs to that artifact hash.
It is explicitly not the joint authority-bearing `KaidoProductRelease`. This is
an integrity and restoration boundary, not a promotion of OSM/provider surface
geometry, unreviewed movements, or the candidate graph to released-road, lane,
realtime, or field authority.

`inspect-network-live-coverage` builds the snapshot-wide authoring worklist
without enumerating every possible entry/exit RoutePlan. For the 2026-08-04
snapshot it identifies 29 JCTs with choices between available expressway
mainlines, 82 incoming approaches, and 165 candidate incoming/outgoing movement
pairs. 163 of those movements have a source-bound released definition; the
two 本牧JCT movements from the Bayshore westbound approach — staying on the
Bayshore, and onto the start of K3 that the 2026-10-12 topology review
restored — are not yet reviewed. The opt-in exhaustive admission audit pins
these two as the only decisions that refuse Start. The 浅田 上り exit ramp,
which OSM tags ref=K1 and which leaves K1 at node 4360978732, a node listed
under 生麦JCT, is a reviewed surface exit branch rather than a movement. The former KK
Line branch at Kyobashi is bound to the retained
East Ginza surface exit under the operator's 2025-04-05 closure notice, so it is
not inventoried as an available expressway movement. Terminal exits and
connections leading only to the closed Yaesu Route remain recovery/egress
divergences, not JCT-guidance work. Graph
adjacency is inventory only: it does not assert that every pair is lawful.
Route-local coverage counts a fork as JCT guidance only when its graph node is
bound to an official JCT complex, or when a source-bound released definition
explicitly covers a following fork in that complex. A same-route parallel
mainline split with neither identity stays a non-JCT graph divergence and never
forces the product to invent spoken guidance. The explicit-definition exception
keeps multi-node complexes such as Edobashi from losing a second reviewed prompt.
The snapshot also carries the official direction vocabulary for every route,
derived from the directional IC catalog. Released JCT definitions bind one of
those official values to exact incoming and outgoing directed-edge IDs plus the
operator detail hash; OSM relation member roles are not treated as direction
authority because most routes do not publish them consistently.

Debug builds expose labeled replay using the deterministic 15 m/s
trace with at most 30 meters between samples and an explicit 20x wall-clock
multiplier; a Release build has no replay entry. `WholeShutoPlanningLocationController` owns a when-in-use foreground
Core Location lifecycle only for the planning origin. It stops updating once a
fix is within 100 m, or 12 seconds after it starts, and restarts on foreground
return or an explicit current-location request. An admitted live drive
starts its separate When In Use session in the foreground and keeps it active
through screen lock and temporary app switching. It
cannot create a live navigation session from the candidate graph alone. The
live enrollment seam accepts only one `KaidoLiveJourneyAdmission` whose complete
selected `RoutePlan` equals one foreground-authorized `KaidoProductRelease`.
MapKit surface legs remain bounded presentation inputs around its expressway-only
`JourneyPlan`. It then
constructs `KaidoProductNavigationRuntime`, `ShutoLiveDriveSession`, both
boundary adapters, and the observation adapter before attaching the shared
serial navigation location controller. Device fixes reject invalid, stale,
future-dated, independently ambiguous, and distributed-build simulated input.
Between the entry and exit boundaries the session admits a fix — raw HIGH, or
MEDIUM when every candidate is a nearby ordered occurrence of the active
RoutePlan — only while no reachable off-plan road lies within twice the
fix's accuracy allowance of the matched edge. A reachable road is a branch
leaving the plan at or after the last occurrence where the car was matched
clear of every such branch; a ramp merging into the plan or a stacked road
the car never left the plan for is geometry, not a place it can be.
The matcher weighs only the passes of a repeated road the car can be on: from
twelve occurrences behind admitted progress to the farthest occurrence it can
have reached since, under the session's 40 m/s-plus-100 m reach rule. A road
whose every pass lies outside that window is matched as an off-plan road. It
competes, and counts as a road the car can drive onto, only where the car can
leave the plan for it within 3 km of an occurrence in the window — the lap a
loop already drove after a missed exit, or the road a passed-by PA stop leaves
for the next lap — never a road beside the plan that only another lap leads
to, and the next stretch of it is no rival to it. Matched off the plan, such
a road is still that later pass: joining the plan there from it costs the
matcher the same skip from where the car was last on the plan as a jump
along the plan would, so a later pass beside the car — the Ohashi spiral
above the C2 approach — does not become the car's place once the window
grows to include it. From the occurrence the
plan leaves at its final exit, the road it leaves there — on a loop, the lap
it began on — runs beside the exit ramp: it holds back only the final
occurrence, so the progress of that occurrence and of the ramp is admitted
while completion still waits for the car to be clear of that road, which
stays one the car can drive onto until then. The route end weighs only roads
the plan leads to from twelve occurrences behind admitted progress on: the
other carriageway of a radial the drive came in on, and its exit at the same
interchange, are roads the car can no longer be on, so neither shortens the
exit's coverage nor stands between a fix and the planned exit. Once the
matcher has placed the car on an off-plan road it could have left the plan
for, that road keeps competing with any match on the plan it does not lead to
within the 40 m/s-plus-100 m reach since that placement, for up to 30 s and
while a road it leads to stays near the fix: a match beside a branch the car
took is a jump between roads, not the car rejoining the plan.
`NavigationSessionUpdate.admittedConfidence` carries that decision, and
presentation reads it, never the raw matcher value. The seam cannot mint
`EntryTransitionAdmissionContext`,
`SurfaceEgressAdmissionContext`, or an `isReleased` surface option from an asset
hash or a MapKit response. Two consecutive accepted off-route observations may
replace only the active MapKit surface leg from the current coordinate; a
15-second cooldown prevents request churn, and the exact Shuto plan is never
recomputed. No reroute is requested while the entry adapter's matcher places
the access fix on a corridor road: the car has left the ordinary-road leg
for the expressway. Every access fix also goes to the release-bound entry
admission, whose route-head test decides entry wherever the provider's leg
happens to end; within 60 m of that end the drive shows the entrance
transition, and two consecutive fixes off every corridor road beyond 80 m of
it return the drive to the access leg. Presentation waits for that same second observation: one fix off
the line leaves the position available and the current step on screen, because
a single sideways fix beside a tower is a mismeasurement, not a lost route.
Once the second observation confirms it, presentation reports that the drive is
waiting to join the route; it does not relabel a valid fix as weak
positioning. On the surface legs horizontal accuracy only widens the
on-route corridor and never marks weak positioning, and a rejected ramp
admission inside the approach zone leaves the surface position available. The
spoken position-lost notice belongs to a stale fix alone, at most once per
60 seconds, so a flapping signal stays silent. Planning location and replay
never run in the background; only the explicitly user-started live session does. No current path
supplies tunnel
dead-reckoning authority. The live adapter drives the actor's tunnel entry/exit
and multi-observation reacquisition state. Near a tagged tunnel or covered
edge, the App may derive a bounded presentation estimate from the last HIGH
route projection. The tunnel behavior section defines the permitted inputs,
expiry, and limits. This estimate never mutates `NavigationSession`, occurrence
identity, guidance emission, exit handoff, or completion.

`ShutoJunctionGuidanceCompiler` compiles against the released catalog
(`ShutoJunctionMovementCatalog.released`) of 165 snapshot- and
source-hash-bound movement definitions. They bind 163 of the 165 inventoried
available mainline movements — all but the two 本牧JCT movements above — and
admit an exact plan only when its entire decision sequence is covered.
Admission still requires
the exact adjacent edges, shared JCT node, route direction, occurrence order,
and operator-detail hash. The App may render and speak only the reviewed branch
or continuation, Japanese sign target, and route shields. Lane indices remain
`NOT_RELEASED`; insufficient approach-specific evidence keeps the other
transitions silent.

The default shell persists interface and guidance-voice languages separately,
preserves Japanese physical sign text and route shields, and exposes geographic
and whole-route track-map presentations. OSM attribution is a compact
corner credit on every map that draws the network and never grants
navigation authority. The previous C2 and K7
artifacts remain deterministic regression fixtures, not product coverage limits
or active delivery tracks.

Open boundaries remain explicit: no passenger-safe field, tunnel, acoustic,
physical background-continuity, or CarPlay qualification exists; there is no
CarPlay scene; dynamic passage and traffic remain unconfirmed without a current
provider; and lane guidance remains unreleased. Foreground-started live navigation uses
one validated on-device joint `KaidoProductRelease`; field reliability remains
an external evidence boundary that an asset-integrity hash cannot synthesize.
Valhalla remains the leading
shared surface-routing/offline-oracle candidate behind a bounded adapter, while
the pure-Swift route-aware matcher owns live RoutePlan matching.

**Checked:** 2026-08-16

## Decision summary

Use a hybrid architecture:

1. Build the iPhone client in Swift.
2. Use SwiftUI for parked iPhone workflows and a UIKit/CarPlay scene adapter for
   the in-car surface.
3. Keep the route-first domain, strict route compiler, journey state machine,
   recovery, guidance, and route-aware matcher in platform-light Swift modules.
4. Keep MapKit as a bounded surface-access, egress, and geographic-presentation
   adapter, not as the default path-identity source and never as Shuto authority.
5. Maintain replaceable provider adapters and compare MapKit with Valhalla,
   OSRM, and GraphHopper on the same entrance fixtures.
6. Keep Valhalla Meili as the first open-source offline map-matching oracle and
   use the small route-aware Swift online Viterbi prototype as the live matcher
   direction. Feed it through the implemented Core Location boundary, pending
   device profiling and field calibration.
7. Do not make a commercial full-stack navigation SDK or a generic shortest-path
   engine the source of truth for route occurrences, junction movements, recovery,
   signs, toll boundaries, or egress.
8. Use Valhalla as the first shared open-source implementation candidate for
   bounded surface routing and the external HMM oracle, while retaining OSRM and
   GraphHopper as independent executable baselines.
9. Let the product accept a current position or arbitrary resolvable address at
   both ends. Kaido ranks compatible directional entrances and exits and owns
   the Shuto graph search. At route choice, the provider may calculate the two
   ordinary-road legs for every exact Kaido candidate. A complete result set
   may replace surface-distance proxies with provider ETA for ranking and may
   supply comparable full-journey preview metrics. A partial result set retains
   deterministic Kaido ordering and Shuto-only metrics. The provider cannot
   replace a route or change its ordered movements.
10. Generate the distributable Shuto graph from pinned route relations plus
    only connected motorway links. Join current operator route, IC-direction,
    JCT, and PA facts without copying operator maps or images.
11. Keep unavailable facilities in the catalog for honest display, but exclude
    them from route search. The long-term-closed Yaesu Route is the first
    concrete case.
12. Keep recommendation and customization in the same route-choice stage.
    Whole-network customization may pin an exact direction-valid entrance,
    direction-valid exit, and route-cost style, but only the graph planner may
    emit the resulting ordered `RoutePlan`. Draft UI state has no route
    authority.
13. Separate route selection from drive start with one parked journey
    review. The review is ready only when the latest exact `RoutePlan` and both
    bounded surface legs are present. A missing access or egress result fails
    closed with retry; it never skips directly to entry, exit, or a shorter
    synthetic journey. The review offers exactly one way to drive in a shipped
    build: deterministic playback and every launch-argument preview host
    compile under `#if DEBUG`, so a Release binary reaches the driving surface
    only through Core Location.

This is not a plan to recreate nationwide navigation. Kaido owns the small,
safety-relevant whole-Shuto snapshot and delegates bounded ordinary-road access
and egress to a provider.

## Why one navigation SDK is insufficient

MapKit returns an Apple-server route between a source and destination, including
geometry and steps. Its documented request model does not expose a custom road
graph or an ordered list of junction movements and repeated edge occurrences.
It is therefore suitable for a candidate surface leg, but not for compiling the
saved Kaido route.

A private B1 probe now gives this limitation a concrete gate: MapKit produced a
nominally successful ordinary-road candidate along Route 20, but the geometry
was vertically coincident with Route 4. The directed inspector could retain both
a continuous surface interpretation and a continuous expressway interpretation.
Provider avoid-highway metadata and maneuver text did not supply independent
path identity, so the candidate correctly failed closed. MapKit remains useful
for presentation and for candidates that bind unambiguously; it is `RETEST`, not
the sole surface-routing authority for the supported entrance set.

Valhalla, OSRM, and GraphHopper expose more graph and map-matching capability,
but their normal route services still solve a weighted path problem. Kaido must
preserve explicit roads, movements, and repetitions even when they are not the
shortest or fastest path. A generic provider may support that process, but cannot
own its semantics.

The Valhalla comparison preserves the path selected by Valhalla itself. Its
route shape is passed to `trace_attributes` with `shape_match=edge_walk` to
recover ordered edge attributes, OSM way IDs, beginning OSM nodes, and digitized
direction. Rematching a MapKit polyline with another engine would only create a
second inference and must not be treated as proof of MapKit's chosen road level.

The provider-neutral contract now accepts optional `selected_path_evidence`
only after a provider's complete path has been translated to exact Kaido
directed edge IDs and bound to the same network snapshot. The Swift inspector
then requires the evidence's provider dataset ID to match graph provenance and
checks path continuity, geometry, terminal anchor, expressway edges, and toll
domains. MapKit leaves the field absent.

The Swift `OSMSelectedPathTranslator` implements the exact translation. A
private shared-snapshot Valhalla 3.8.2 build and Kaido graph were produced from
one pinned Kanto source with the same explicit dataset ID. A later rebuild uses
the complete, same-day Japan PBF for administrative polygons while retaining the
bounded Kanto road input. Valhalla reports `has_admins=true`,
`has_timezones=true`, Tokyo as country `JP` / state `13`, and
`drive_on_right=false`. The three Shinjuku origins each passed three repeated
hard-gate runs after this rebuild: the translated paths contain one, eight, and
84 Kaido edges for same-side, cross-direction, and nearest-incompatible origins.
This proves the bounded path-identity and Japanese admin context contracts,
including the stacked Route 20/Route 4 case. It does not release the entrance or
approve production operations.

`SurfaceRoutingBuildManifest` records the engine image digest, provider dataset
ID, source and artifact checksums, admin/time-zone capabilities, the selected
path identity protocol, and checksummed admin observations. Structural validation binds
the manifest to Kaido graph provenance. The stricter release profile additionally
requires every mandatory source/artifact role, a Tokyo left-driving observation,
and zero release blockers. The private build intentionally remains `LAB_ONLY` because its
road coverage is bounded and operational, distribution, sign, lane, and field
review are incomplete.

`ValhallaSurfaceRouteProvider` and `URLSessionValhallaHTTPTransport` now implement
the bounded HTTP flow: POST one `/route`, pass that exact encoded shape to
`/trace_attributes` with `shape_match=edge_walk`, normalize the response, enforce
the manifest dataset ID, translate to Kaido edges, and only then return a generic
surface candidate. Deterministic tests use a transport stub; no live provider is
called from CI. The public probe CLI also requires an explicit
`--allow-live-valhalla` acknowledgement, validates the manifest, derives the
terminal OSM node from the reviewed approach edge, and uses bounded timeout and
response-size policies. A supervised private local 3x3 window passed through
this exact URLSession boundary; long-running service operations remain open.

The provider route request also binds the destination to the fixture's reviewed
heading and heading tolerance and sets destination `node_snap_tolerance=0`.
Without those fields, the expanded five-entrance corpus showed two fail-closed
errors: a stacked destination could terminate on the edge before the reviewed
approach, and a short final fractional edge could disappear into Valhalla's
default node snap. The constrained request restored one exact selected path
without weakening any inspector gate.

The independent OSRM baseline uses a deliberately weaker but still exact
identity contract. The adapter requests `annotations=nodes`, a full GeoJSON
shape, steps, one route, and the reviewed destination bearing. Its build must set
`osrm-extract --data_version` to the manifest/graph dataset ID; a missing or
different response `data_version` fails closed. `OSMNodePathTranslator` maps
every consecutive OSM node pair to exactly one Kaido directed edge and rejects
parallel-pair ambiguity rather than guessing an OSM way. The inspector then
binds the returned geometry to that complete edge sequence and applies the same
terminal, early-expressway, and toll gates.

The pinned car profile does not accept the combined `motorway,toll` exclusion
used by the default surface preference. The bounded adapter prioritizes
`exclude=motorway` when both preferences are requested, then treats every
expressway edge and forbidden toll domain as a Kaido graph hard gate. Provider
avoidance remains a search hint; it is not the safety decision.

OSRM's default car profile is right-driving unless a way tag, profile setting,
or location-dependent property overrides it. The private LAB_ONLY build first
failed this gate, then used the official `--location-dependent-data` mechanism
and returned `driving_side=left` for every diagnostic step. All nine Shinjuku
runs passed through `OSRMSurfaceRouteProvider`, `URLSessionOSRMHTTPTransport`,
and the public probe CLI with one path variant and no unmatched, ambiguous, or
disconnected selected edges. The synthetic bounded driving-side polygon proves
the mechanism only; a release boundary source, broader coverage, operations,
distribution review, and field evidence remain blockers.

The independent GraphHopper 11.0 baseline uses a different exact identity
protocol rather than pretending it retains a complete OSM node path. The build
disables route-point simplification at import and request time and exposes
directional `edge_key`, `osm_way_id`, and `country` path details. Every detail
array must exactly partition all route point-pairs. `OSMWayPointPathTranslator`
then requires the complete path to resolve to exactly one same-way, continuous
Kaido directed-edge sequence from the same dataset. Short rounded point pairs
may have more than one local candidate only when whole-path continuity collapses
them to the same unique sequence. Provider edge keys are provider-local and
never become Kaido IDs. Missing points, gaps, unresolved parallel ambiguity,
changed way identity, disconnected edges, and repeated edges fail closed.

`GraphHopperSurfaceRouteProvider` verifies `/info` before every `/route`: engine
version, profile, required encoded values, and a non-epoch road timestamp must
match the checksummed manifest. Its URLSession transport exposes only these two
GET endpoints with the same 15-second and 8 MiB limits as the other self-hosted
adapters. A private Shinjuku 3x3 run passed all six gates with 1, 8, and 44
translated Kaido edges and no unmatched, ambiguous, or disconnected result.
GraphHopper 11.0's navigation response conversion hard-codes a right-driving
field, so its prose remains diagnostic; Kaido retains Japanese driving-side and
Japanese, Chinese, and English `GuidanceFrame` ownership.

A shared-snapshot expansion then bound five directional entrances and three
origin classes per entrance. Every final GraphHopper, OSRM, and Valhalla window
passed 45/45 requests, or 135/135 total. GraphHopper and OSRM chose almost the
same distances; Valhalla chose longer legal surface paths for several difficult
origins. The result selects an architecture, not a universal shortest-path
winner: Valhalla leads because it covers both routing and HMM comparison, while
Swift hard gates and occurrence semantics remain authoritative and the other
two engines remain executable controls.

Valhalla route narration is provider prose, not product guidance. The adapter
requests only an explicitly supported Japanese or English locale and currently
returns the primary route candidate. Chinese guidance, actual Japanese sign
text, route shields, transliteration, lane semantics, and all three product
locales remain structured `GuidanceFrame` data owned and versioned by Kaido.

## System boundary

```text
┌──────────────────────────────── Apple client ───────────────────────────────┐
│                                                                            │
│  SwiftUI iPhone UI                 UIKit + CarPlay templates                │
│          │                                      │                           │
│          └──────────── Presentation snapshots ──┘                           │
│                                 │                                          │
│                     NavigationSession actor                                │
│                                 │                                          │
│  Core Location ──► Observation normalizer ──► Route-aware matcher          │
│                                 │                    │                     │
│                                 └────────► Journey reducer                 │
│                                               │                            │
│                                      Guidance planner ──► TTS              │
│                                               │                            │
│  MapKit / provider ──► SurfaceRouteCandidate ─┤                            │
│  Snapshot store ─────► Strict route compiler ─┘                            │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
                                  ▲
                                  │ versioned compiled snapshot
                                  │
┌──────────────────────────── Offline data toolchain ────────────────────────┐
│ OSM candidate graph + operator evidence + review records                   │
│     ──► topology validation ──► movement/sign review ──► released snapshot │
└────────────────────────────────────────────────────────────────────────────┘
```

The presentation layer never infers route progress. It renders immutable
snapshots from the navigation session. MapKit, Core Location, CarPlay, and TTS
are adapters around the domain rather than dependencies of it.

## Swift module boundaries

Start as one Swift package with a small number of targets. Split further only
when measurements or independent release needs justify it.

| Module | Owns | Must not import |
|---|---|---|
| `KaidoDomain` | IDs, graph entities, occurrences, released guidance/frame semantics, status, evidence metadata, value types | MapKit, Core Location, CarPlay, SwiftUI |
| `KaidoRouting` | strict compilation, parked route-editor session, entrance ranking, recovery search, egress precomputation | SwiftUI, CarPlay |
| `KaidoNavigation` | journey reducer, route-aware matcher, confidence, prompt scheduling | SwiftUI, CarPlay |
| `KaidoSurfaceRouting` | provider-neutral surface requests, candidates, fixture validation, inspection gates, probe records | MapKit, Core Location, route-plan mutation |
| `KaidoData` | versioned snapshot loading, spatial index, migration and integrity checks | UI frameworks |
| `KaidoAppleAdapters` | Core Location, Core Motion, MapKit, AVFAudio, lifecycle translation | route-policy decisions |
| `KaidoPresentation` | phone and CarPlay presentation snapshots and localized formatting | graph search implementation |
| app targets | iPhone scene, CarPlay scene, dependency composition | duplicated domain rules |
| test support | portable E2E adapter, replay clock, provider probes, benchmark reporting | live services in deterministic suites |

Use Swift value types at module boundaries. The implemented `NavigationSession`
actor serializes the route-bound matcher, conservative matcher-to-location
projection, navigation reducer, DecisionZone distance bridge, prompt emission,
restriction, tunnel, CarPlay-ownership, and Finish drive events. Its internal
state transitions remain pure reducer functions so deterministic simulation does
not need an actor, clock, device, or main thread. Matcher reset/restart never
rewinds engine progress. The actor does not fabricate entry-transition forward
continuity from one matcher estimate. Before strict-route entry, the ordinary
matcher path may update confidence diagnostics but cannot advance an occurrence
or schedule guidance. `CoreLocationEntryTransitionAdapter` instead consumes the
immutable admission context supplied by `KaidoProductNavigationRuntime`, matches
against the exact release-bound corridor, and emits a package-only
`EntryTransitionEvidence`. The actor rejects simulation, stale/replayed or
receive-reversed observations, release identity drift, fixes away from every
corridor road or resolved to a road the plan does not use, mismatched heading,
and backward progression. The adapter passes the matcher's own estimate on;
nothing is relabelled onto the first route edge. A road the plan drives more
than once — a loop can drive the road beside its entrance again near its end —
is matched only on its passes in the route head the entry gate weighs
(`RoutePassReach.routeHead`); its later passes are an off-plan road there, so
the matcher cannot settle on a pass the car has not reached. A driver's join
has no route head to bound it: the adapter reports the earliest pass the car
can have reached since the adapter first saw it, under the session's
40 m/s-plus-100 m reach rule, with the matcher's own confidence. Because the
corridor holds expressway roads only, a street beneath or beside a ramp can
match the ramp as confidently as the ramp itself, so presence near the ramp is
never entry. Entry needs at least three ordered, heading-compatible MEDIUM or
HIGH route-head fixes whose residual fits their accuracy, and a log-likelihood
ratio of at least 9 that the fixes lie on the route head rather than on the
straight continuation of the reviewed approach. Only fixes where the two are
at least 20 m apart are weighed, because correlated GPS error would otherwise
let one hypothesis drift ahead where they coincide. A route head that never
leaves its approach line cannot confirm entry. Once three such fixes have
followed the car and the ratio has passed, an ordered, heading-compatible LOW
route-head fix whose residual fits also confirms entry, at the occurrence the
fixes above LOW reached: where the plan's first fork comes just as the head
clears the approach line, a car on the other road runs beside the head and the
matcher holds it LOW there. A LOW fix never counts toward the three and never
advances progress, and it confirms entry only on that occurrence or the next.
Entry further behind the car would leave the roads beside the head reachable
from progress, so every fix after entry would compete with them and stay
below HIGH. Strict-route navigation starts
at the occurrence the evidence reached, with the ramp behind it recorded as
driven, and route matching restarts there. The current 45-degree
heading and ten-second age gates are conservative implementation thresholds, not
field-calibrated release values. The Core Location adapter preserves
`courseAccuracy` and `speedAccuracy` on the matcher observation as well as in
calibration provenance. A reported course uncertainty larger than the baseline
heading sigma reduces that bearing's emission weight, while speed uncertainty
widens the time-distance transition tolerance. Invalid negative uncertainty
remains absent evidence. KR-S19 executes the positive and fail-closed paths.

A drive can also start when the car is already on the expressway. No phone
sensor separates an elevated Shuto carriageway from the surface road beneath
it — factory navigation units solve this with a wheel-speed pulse, a gyro, and
3D road elevation, and still misread the Shuto — so such a drive never meets
the reviewed ramp and would wait for it indefinitely. The product follows the
same answer Japanese phone navigation settled on: give the driver the one-tap
correction the sensors cannot make, but only where the sensors say it is
plausible. During `SURFACE_ACCESS` and `ENTRY_TRANSITION` the App feeds every
fix to a second matcher session over the same release-bound corridor
(`liveRouteJoinObserver`) as an on-route position, with no admission
consequence. `RouteJoinOffer` shows "already on the expressway" once that
estimate passes the join admission's own position gate and continuity run
(below), and withdraws it ten seconds after the run last held: the matcher
abstains for a few fixes at a time on real geometry, and a button that
vanished for each of them would flicker while driving. A car on the
ordinary-road approach, on the ramp, or anywhere the matcher cannot place it
sees no offer. Declaring from `SURFACE_ACCESS` ends the surface leg and moves
the drive to `ENTRY_TRANSITION`, where the join takes the next fixes.

The declaration grants no position. It opens `RouteJoinAdmission` for 45
seconds, during which `CoreLocationEntryTransitionAdapter.adaptRouteJoin`
offers the matcher's own estimate — including the occurrence it resolved, on
the pass the car can have reached — with none of `adapt`'s route-head
substitution. The admission is deliberately
stricter than ramp entry, because no reviewed edge sequence backs the
transition: a 30-degree heading window instead of 45, a resolved edge and plan
occurrence at MEDIUM or better, and a `RouteJoinRun` of three consecutive
fixes no more than six seconds apart whose occurrences advance forward along
the plan by no more than the matcher's longitudinal candidate window (12).
MEDIUM is admitted deliberately: the matcher caps an estimate at LOW whenever
an independent edge — a stacked or parallel carriageway — competes, so MEDIUM
means only that a longitudinally adjacent plan segment was also near the fix.
On the bundled snapshot a mainline occurrence is one OSM segment of a few tens
of metres, so at driving speed consecutive fixes fall on successive occurrences
and list the neighbouring segment as a second candidate; the earlier contract
(HIGH only, single candidate, one held occurrence) was observed on 2026-09-11
over 29 consecutive on-route C1 fixes never to be satisfiable while moving.
`NavigationEngine.joinStrictRoute` then records every
occurrence ahead of the join as skipped rather than completed, so the journey
never claims passage it has no evidence for, and stamps
`DRIVER_DECLARED_ROUTE_JOIN` so a join stays distinguishable from ramp entry
in the audit state. The App reads that stamp to leave the entrance
unconfirmed: the review names no entrance, the toll row shows only the cap
(the Shuto tariff is priced between toll points, so no band exists without an
entrance), and the drive record is saved as "入口未確認". Parked at the end,
the driver may name the entrance from the ones whose ramp lands on a plan
edge ahead of the joined occurrence; the band and the record follow. Ramp
entry never triggers this, and neither does an added lap, which carries the
drive over rather than joining again. A declaration the matcher cannot honor lapses and the App
says so. KR-S24 executes the positive and fail-closed paths.

The join is deterministic policy only. Whether a declared join lands on the
correct carriageway on the real network is unproven field behavior.

The lap count of a loop can also change from behind the wheel, and the two
directions are not symmetric. Dropping one moves inside the plan the drive is
already running: `ReleasedNavigationRuntimePolicy` now carries
`lapBoundaryOccurrenceIDs` — `n` laps as `n + 1` marks, validated to resolve in
the plan and strictly increase — and `NavigationEngine.skipOneLap` uses them to
find the same road in the next lap: the occurrence of the same movement or
edge, at the same rank among that road's occurrences in its own lap. Laps are
not equal in length once a PA stop sits in one of them, so a fixed offset would
land on the wrong road. A road the next lap does not drive — the inside of a PA
stop only this lap makes — has no counterpart, and the request is refused. The
App asks; it never names the target, so it cannot ask the drive to jump
somewhere the release did not describe. The lap passed over is recorded as
skipped, and the transition is stamped `DRIVER_DROPPED_ONE_LAP`. A route without laps carries no marks at
all, and the key is absent from its encoded policy rather than empty, so
released artifacts for routes that never had laps stay byte-identical.

Adding a lap cannot move inside the plan, because `RoutePlan` is immutable and
its occurrences are laid down one lap at a time. `addOneLap` therefore plans
the route again with one more lap and builds its own release. That plan repeats
the current one occurrence for occurrence up to where the drive is, so
`NavigationSessionCheckpoint.carried(from:onto:journeyPlan:)` moves the current
checkpoint onto it unchanged — same occurrence, strict route, what was driven,
skipped and spoken — and refuses outside the strict route or where the two
plans part. The new session restores from that checkpoint and must place the car
itself, through the same post-restore reacquisition a relaunch uses. Until it
has, the current drive keeps taking every fix and guiding, and the new session
sees the same fixes; the swap is dropped if the drive leaves the shared road or
the strict route first. Any failure leaves the current drive as it was. The
drive record and the cues already given survive the swap; the plan does not.

A drive can also be put down for a break. A car parked at a PA leaves the route
corridor — PA access and return are directional facilities, not RoutePlan
occurrences — so a drive left running there reports a degraded position and
opens a recovery search for a stop the driver chose. `restLiveJourney` instead
releases Core Location and the voice, cancels the freshness watchdog, and
persists the checkpoint, while `NavigationSession`, its phase, and its current
occurrence stay exactly as they were. Resting is an input suspension, not a
journey phase; the navigation core never learns about it. The return is
`resumeLiveJourney`, the same path a backgrounded drive already uses, and the
matcher reacquires from wherever the car actually is, with ordinary recovery
handling a PA return that lands further along.

Only touch or Siri brings a rested drive back, so rest — button and Siri
alike — is refused while a fresh fix reports a known speed above 1 m/s. A car
parked under a PA roof often reports Core Location's negative "unknown" speed
or no fresh fix at all, and neither refuses it. Rest, reset and End advance the playback generation and a lap swap
replaces the session; a fix whose actor call outlives either is dropped rather
than written over the state that replaced it, and a checkpoint captured for a
session that is no longer live is not persisted. Location starts only from an
active scene, so a Siri resume that runs before the app is in front reports the
drive still paused instead of reporting a drive nothing is feeding.

The pure Swift guidance and presentation path now implements this boundary.
`GuidanceFramePlanner` consumes a `NavigationSnapshot`, RoutePlan-bound released
definitions, and one fresh resolved occurrence/distance observation. It never
reads coordinates or mutates RoutePlan progress. `NavigationEngine` owns the
prompt ledger and returns a transient matching `GuidancePromptEmission` only when
a reviewed threshold is first crossed.

`NavigationPresentationProjector` consumes one immutable `NavigationSnapshot`
plus one occurrence-scoped `GuidanceFrame` and produces phone, CarPlay, and voice
values. Both visual surfaces carry the same route-plan ID, current occurrence,
anchor occurrence, next movement, DecisionZone, prompt and anchor IDs, prompt
stage, distance, Japanese and localized decision-point names, maneuver, lane
preparation, marker certainty, route shield, Japanese sign target, passage
evidence, interaction policy, an optional released `JunctionViewDefinition`, and
an optional Finish drive exit; only
`isPrimarySurface` differs across a CarPlay handoff. The voice locale is selected
separately from the interface locale. `voice.shouldSpeak` is true only when the
request carries an emission matching the frame and persisted engine ledger.

`GuidanceSpeechScheduler` is the platform-light final admission boundary. It is
bound to one exact RoutePlan and keys consumption by prompt, anchor, and anchor
occurrence. Persistent frames, duplicate adapter delivery, another RoutePlan,
and inconsistent phone/CarPlay identities cannot create speech. A newer
occurrence-scoped prompt may replace an older active prompt. An instruction
that actually started remains consumed after interruption. A rejected start
releases its output reservation; only a fresh actor-resolved frame for the same
still-upcoming, previously emitted prompt can authorize another attempt. A
persistent frame alone never creates a new authorization.

`GuidanceSpeechCoordinator` connects that scheduler to an injected output.
During live surface access and egress it also accepts provider-owned ordinary-
road step commands bound to the same exact RoutePlan. The model speaks the
current step at surface-leg start, admits the next step once within 250 meters
only after the current step has started,
and gives each recalculated leg a new generation so a changed first step can be
spoken. A new route starts at the fix that prompted the recalculation. Both
surface drivers require two consecutive subsequent fixes on the route before
speaking a replacement step. Further misses restart that count. Repeated
recalculations during the same unresolved deviation share one status notice.
A non-imminent access or egress step lets the rerouting notice finish. Direct
exit handoff speaks the first street step without starting an exit notice
that would be cut off in the same update. Refusal due to priority or unavailable
audio does not consume an unplayed step. Each identity permits three start attempts, spaced at least two seconds
apart; a real interruption recovery opens a new attempt opportunity. Output
occupancy expires after 30 seconds, with a typed timeout status. These are
delivery bounds for short guidance, not road-authority or acoustic claims.
The coordinator silences obsolete maneuvers at phase changes, at a genuinely
stale position, and once the car has left a cue's approach window or its
movement is skipped. A coarse fix (30 m or more, routine under elevated roads)
leaves guidance progress unresolved, not contradicted, so a junction cue
already speaking is allowed to finish: the engine emits each prompt once, and
cutting it off there would lose it for good.
Released expressway speech may replace surface speech; surface speech cannot
replace an active released prompt. Provider text, geometry, and timing remain
bounded presentation inputs and never create or mutate expressway guidance
authority.
The exit handoff explicitly ends obsolete expressway speech before admitting
the first surface instruction. Current-step delivery precedes preannouncement
after a positioning gap. Ordinary-road maneuver progress rejects fixes at least
ten seconds old or with at least 30 meters of reported uncertainty, matching the
existing matcher's stale/low evidence boundaries. Informational start, entry, exit, rerouting, rejoin,
position-loss/recovery, rest/resume and completion notices use the selected
voice language, are episode-scoped, and yield to maneuver guidance. Recovery
without a rejoin path speaks only for the two causes that arise with the car
clear of the plan, once each per recovery: 予定の出口を通過しました when
exit confirmation lapses, and 案内ルートから外れています as recovery begins on
`DEPARTED_BY_UNIDENTIFIED_ROAD`. Neither is spoken in the update that hands
over or completes the drive, which speaks its own line. A lost
position produces one notice per outage, and the 60-second cooldown belongs to
the drive, so a lap swap does not reopen it. Muting drops a pending notice and
a notice raised while muted is not queued, so unmuting never speaks old news.

Full speech also provides orientation between maneuvers. Only a fresh HIGH
admission on the active strict route can trigger a distance update about the
next reviewed junction. It requires more than 1.5 km of approach and 90 seconds
of quiet, at most once per 2 km band per outgoing occurrence. A preview of a
continuous covered stretch of at least 1.5 km can speak 150–650 m before the
portal after 12 seconds of quiet. These status messages yield to released
maneuvers and never advance a guidance anchor. A recovery near a decision
within 1.2 km leaves the audio channel to that decision. A notice clears
from the pending slot as soon as speech starts, including during an outage.
MapKit ordinary-road text retains its
provider language, and the language settings explicitly disclose that boundary.
For released expressway prompts, the iOS `AVSpeechGuidanceOutput` resolves only
the requested reviewed locale. Provider surface commands instead retain the
language code associated with the provider's localized instruction. The output
enumerates only voices already installed on the device, excludes novelty and
personal voices, and ranks premium, enhanced, then default quality. The locale's
release identifier is translated to an exact synthesis locale before voice
resolution: Japanese uses `ja-JP`, Simplified Chinese uses `zh-CN`, and English
uses `en-US`. A generic release-language tag such as `zh-Hans` or `en` is not
passed directly to the Apple voice API.
The parked voice list ranks installed voices by quality. Playback and audition
both resolve the explicit eligible selection or the system locale default,
without enumerating all installed voices during a navigation prompt. A persisted
identifier is stored independently for each synthesis locale. A removed selection
uses the system default and is shown as unavailable when the parked list refreshes.
The chosen identifier, name, locale, and quality remain observable without
granting speech authority.
Short guidance keeps Apple's neutral rate and pitch; app-side tuning does not
slow or lower compact voices in a way that exaggerates synthetic cadence. These
values do not rewrite reviewed spoken content. Parked audition and admitted
navigation speech use the same utterance configurator for rate, pitch,
pre-delay, and post-delay, so audition cannot silently differ in timing.
`NavigationVoicePresentation` separately preserves the exact released
`spokenText`, its reviewed term-level `spokenForms`, and a derived
`synthesisText`. `GuidanceSpokenFormRenderer` applies exact source terms
longest-first against the original string, never cascades through replacement
output, and leaves an already expanded surrounding form unchanged.
`GuidanceSpeechCommand` carries both identities: exact offline-audio lookup
continues to use `spokenText`, while `AVSpeechGuidanceOutput` alone passes
`synthesisText` to Apple.
The output
uses `AVAudioSession.Mode.voicePrompt` with temporary `duckOthers` and
`interruptSpokenAudioAndMixWithOthers`, activates audio only for an admitted
prompt, and deactivates with `notifyOthersOnDeactivation`. It observes Apple
audio interruptions, cancels current synthesis, and deliberately does not
resume stale navigation speech. Missing installed voices and audio-session
configuration or activation failures remain typed, observable blocked states.
An interruption-began event never synthesizes an interruption-ended event.
If the end notification is absent, a current valid instruction can attempt
actual audio-session activation at most once every two seconds. Only success
confirms recovery. Bluetooth output changes invalidate the old playback; media
services reset detaches and recreates the synthesizer. Explicit stop remains
stopped across audio notifications. The alternate WAV output also supports
activation-based recovery and ignores callbacks from obsolete player objects.
The Bluetooth lead-in remains at least 0.6 seconds after applying prosody.
The `app.kaidoroutes` / `GuidanceAudio` system log records submission, synthesis
start, finish, app and system cancellation, cue category, interruption,
output port types, audio-session error codes,
playback deadline expiry and exhausted start retries.
It does not record coordinates, spoken text, or Bluetooth device names.
This implements reviewed-form delivery, scheduling, and lifecycle ownership;
actual pronunciation, output-route timing, interruption behavior on real
phone/CarPlay hardware, and driver comprehension remain device evidence gates.
The app cannot download an Apple
voice asset; when a device has only default quality, the preview says so rather
than claiming neural or enhanced synthesis, and exposes the device Spoken
Content installation path after real voice resolution.

`GuidanceAudioRelease` is an optional higher-quality offline output layer, not a
second guidance authority. Its manifest is bound to one exact product release,
navigation release, network snapshot, and RoutePlan. It must contain exactly one
record for every released guidance anchor occurrence and each supported speech
locale. Each record preserves the exact reviewed spoken string and hashes both
that string and one flat mono PCM16 WAV resource. Sample rate, duration, byte
count, non-silence, generation or recording provenance, model revision, voice
identifier, licence identifier, source URL, and generation/review chronology
are validated before the pack can be admitted. Schema 1.2 additionally embeds a
reviewer ID, review timestamp, and passed pronunciation, intelligibility, and
audio-quality decisions for the exact WAV hash in every asset record. One
missing, extra, duplicate, corrupt, pending, rejected, future-reviewed, or
identity-drifted record rejects the whole pack.

`ReleasedGuidanceAudioOutput` performs only exact
`RoutePlan + prompt + anchor + anchor occurrence + locale + spoken text`
resolution. A match is played by `AVAudioPlayerGuidancePlayback` through the
same temporary `voicePrompt` audio-session policy. A miss or playback-start
failure falls back to `AVSpeechGuidanceOutput`; a failure after recorded audio
has started is terminal and cannot replay the consumed prompt in another voice.
The product-release catalog must explicitly declare and SHA-256-pin an audio
manifest before the runtime composes this output. A product may declare multiple
independently complete packs. Each choice has one stable selection ID, localized
display names, an exact audio release ID, and a manifest hash; duplicate or
partial choices reject catalog construction. The parked user explicitly selects
the installed device voice or one declared pack. That preference is scoped to
the product release and frozen when its navigation runtime is created. A stale
choice clears to the device voice instead of selecting another pack. No audio
release is present in the current preview catalog. Locally generated auditions
are selection evidence only and cannot enter navigation unless they are
reviewed, complete, declared, and packaged through this release gate.

`GuidanceAudioRecordingWorklistCodec` derives the complete immutable recording
surface directly from one validated product release. It carries exact
occurrence/text identity and deterministic filenames but no model choice or
release authority. `GuidanceAudioReviewChecklistCodec` prepares one deterministic
checklist bound to the exact worklist and local WAV hashes with every decision
`PENDING`; it never contains audio bytes. `GuidanceAudioReleaseAuthor` combines
that human-completed checklist with exactly one reviewed provenance profile per
supported locale and local PCM16 WAV files, recalculates hashes and metadata,
then re-runs the complete release gate. Synthetic product and audio evidence
scopes must agree; a released-road product requires `RELEASED_ASSET`. The
`kaido-release` CLI exposes worklist export, review preparation, manifest build,
and independent manifest/resource validation without permitting manual prompt
identity or text substitution.

The parked pre-drive sound check is a separate Apple-adapter boundary.
`GuidanceVoiceSetupModel` may select Japanese, Simplified Chinese, or English,
persist a device-local installed-voice preference for each language, and always
supplies the corresponding fixed representative route-shield/destination
sample. If an explicit preference has a higher-ranked installed candidate, the
model may audition that exact candidate without mutating navigation. Only an
exact completed audition plus explicit user confirmation persists the
candidate; resolved-voice drift fails closed and its later output callbacks
cannot reopen confirmation.
`AVSpeechVoiceAuditionOutput` receives only an exact locale, optional identifier,
and sample text. It has no RoutePlan, occurrence, frame, emission, prompt, or
ledger input, so audition cannot enter `GuidanceSpeechScheduler` or consume
one-shot authority. The App derives audition admission from its declared parked
interaction context and treats any other context as moving and blocked. The
admitted navigation output reads the preference only while resolving a voice
for a real `GuidanceSpeechCommand`; all scheduling, replacement, and
exactly-once behavior remain unchanged.
`GuidanceAudioSourceSetupModel` separately owns the product-scoped playback
source choice. It never receives route progress or prompt authority. Its menu
shows only the device voice and complete hash-bound packs already admitted by
the selected foreground product. The fixed sound-check sample continues to
audition the installed device voice; an offline pack does not claim an audition
sample that its exact release did not contain.

`JunctionViewDefinition` is renderer-neutral data, not a retained provider image.
It contains normalized approach, selected, and alternative paths; zero-based
left-to-right allowed and preferred lane indices; route shields; the Japanese
sign target; a checked date; and source-reference IDs. It is bound to one network
snapshot and movement occurrence. Only `RELEASED` evidence projects. Phone and
CarPlay receive the same immutable value; the later Apple adapter may rasterize
it for `CPManeuver.junctionImage` and map its lanes to supported CarPlay lane
guidance APIs without owning or inferring road semantics.

The whole-Shuto candidate network also supports narrower
`ShutoJunctionMovementDefinition` values when branch direction and sign text are
reviewed but lane indices are not. These definitions are snapshot-bound to one
exact adjacent-edge transition and JCT node and never become
`JunctionViewDefinition` or CarPlay lane guidance. The phone may render only
their reviewed branch path, Japanese sign target, and shields while stating
that lane indices are not released. Any source-hash, snapshot, direction, node,
edge, or occurrence drift suppresses the inset.

The released movement catalog covers the admitted exact junction approaches.
The route planner promotes each exact reviewed outgoing edge
occurrence to `JUNCTION_MOVEMENT`; `ShutoPlannedRouteRuntimeCompiler` then binds
the approach occurrences as anchors and compiles one DecisionZone with a final
commit cue and, where the approach allows it, a preparation cue up to 900 meters
ahead. Preparation stays after the preceding decision and needs at least 200
meters of separation from the commit threshold. Short approaches retain only
their commit or reviewed compound instruction. Each stage emits once, with no
historical preparation playback after a skipped anchor or a later commit. The catalog
preserves approach-specific Japanese sign targets, route shields, and a reviewed
left, right, or mainline-continuation instruction. The App projects phone and
voice from the same `NavigationSessionUpdate`. None of these definitions
implies lane preparation; lane preparation remains `NONE`, and every transition
without sufficient approach-specific evidence remains silent and neutral. The
current evidence-blocked set and reasons are recorded in
`docs/product/principles.md`, not inferred from missing code.

The projector fails closed when prompt, anchor occurrence, movement occurrence,
or DecisionZone identity is absent; the frame does not belong to the current
occurrence; distance is invalid; a voice emission disagrees with the frame or
ledger; the Japanese decision-point name is absent or drifts from its Japanese
localized value; any release locale is incomplete; a locale replaces the
Japanese sign target; CarPlay ownership contradicts connection state; or the
selected Finish drive exit lacks a name in the interface locale. A junction inset
also fails closed when its evidence is not released, normalized geometry or lane
indices are invalid, or its snapshot, movement occurrence, route shields, or
Japanese sign target drift from the active guidance request.
Only `REALTIME_CONFIRMED_PASSABLE` may authorize a positive open-road color;
`NO_KNOWN_CONFLICT_REALTIME_UNCONFIRMED` remains explicitly unconfirmed.
LOW/projected or ambiguous positions become `ESTIMATED` or `UNRESOLVED`, and a
moving decision zone exposes no route editor or required phone touch.

The released frame, pure planner, ledger update, and semantic projection are
executable. `GuidanceProgressBridge` now derives distance-to-DecisionZone from a
HIGH or route-order-continuous MEDIUM Swift estimate only when along-edge
progress, RoutePlan occurrence, directed edge, complete version-bound corridor
geometry, and reviewed DecisionZone entry offset agree. Guidance anchors are
compiled onto the earliest sampled occurrence already inside their
300-meter-or-greater trigger window instead of the single short edge before the
movement. It never consumes the matcher's lateral residual as route distance.
KR-S17 injects an already resolved scalar; KR-S18 executes the matcher bridge
through planning, ledger, and projection. The whole-Shuto runtime compiler now
constructs the candidate corridor and occurrence-bound zones used by replay.
A future live path may reuse those semantic inputs only after an exact
`KaidoProductRelease` independently admits them; the candidate assets cannot
create that authority. Passenger-safe field calibration of matcher and prompt
timing remains a separate evidence gate. The synthetic driving/JCT panel now
has a KR-U09 accessibility baseline: localized assistive projection, non-color
branch/lane cues, actual theme-token contrast checks, and standard plus AXXXL
Simulator UI tests. A separate app panel decodes one complete
`SYNTHETIC_TEST_ONLY` joint release, constructs
`KaidoProductNavigationRuntime`, binds the Apple observation and entry adapters,
and publishes only actor-returned snapshots plus a presentation projection
constructed from the exact same update. Each strict-route update projects phone,
CarPlay, and voice from the same frame. An update without a transient prompt
emission may refresh the visual projection but cannot speak, while a missing or
invalid frame exposes no driving surface. The panel's explicit fixed synthetic
trace exercises that full path without attaching a location manager or creating
UI-owned occurrence progress. A separate foreground-started controller can construct an
automotive `CLLocationManager` only after a release-bound live-input authority
matches the actor's exact product release, navigation release, runtime policy,
snapshot, RoutePlan, and matcher corridor. It requests When In Use authorization
only after an explicit start and serializes callback batches. A bounded callback
backlog drops the oldest pending batch and reports a transient issue without
terminating Core Location. An admitted
active navigation session continues across inactive/background scene changes;
explicit stop, permission downgrade, runtime failure, or completion disables
background updates and drains the current callback. The bundled
synthetic scene supplies a typed authority blocker, constructs no manager, and
keeps strict entry locked. Real-road released assets, full-app focus and
interaction review, installed voice discovery, `CPMapTemplate`, audio routing,
device-matrix layout, and physical display timing remain adapter work and device
gates. Separately, the default candidate whole-Shuto journey has a foreground
`WholeShutoPlanningLocationController` for planning location. Live start selects
an admission by full `RoutePlan` equality, rejects zero or multiple matches, and
attaches Core Location only after the release runtime and surface adapters
construct successfully. Screen lock or temporary app switching preserves that
same active session without a duplicate start, while also writing a current
checkpoint. A session that was not already active still cannot start from the
background. The distributed bundle supplies five
prebuilt whole-Shuto admissions for deterministic startup: C1 inner from
Shibakoen to Shiodome,
Bayshore westbound from Chidoricho to Daikoku-Futo, C2 inner/Bayshore from
Oji-minami to Itabashi-honcho, the Daikoku/Yokohama circuit from
Wangan-Kanpachi to Daikoku-Futo, and the scenic grand tour from Harumi to
Daikoku-Futo. The C1 outer circuit, for example from Kyobashi to Ginza,
resolves through the on-device authoring path. For any other exact selected
`RoutePlan`, the app rebuilds the complete joint release from the bundled
snapshot and released evidence, dates it by the newest evidence it binds
(2026-09-07 at the earliest), content-addresses the encoded plan, and validates a fresh foreground admission.
This succeeds only when every junction decision has an exact released guidance
binding; otherwise it fails closed with the guidance blocker. A released
recovery is optional: a route with no qualifying detour (every junction
decision a released movement binding, no exit ramp) carries none, and a wrong
turn on it is the unavailable-recovery state. No route can inherit
another route's road evidence or live-input authority merely because location
permission or device fixes exist.

Bundled catalog matching and admission construction run off the main actor.
The verified foreground catalog loads once per process, and the whole-network
runtime context, with its validation and network hash, is built once per
product model by the first route that needs it. Junction prompts compile
against the planner's released movement context. Preparation checks
cancellation between route reconstruction, release build, and admission, so a
replaced route stops early; request identity keeps its result from publishing.
Admission construction validates the immutable release, full selected
`RoutePlan`, foreground authority, journey composition, and complete navigation
runtime before exposing foreground input authority. Route selection then
retains a fresh runtime, compiled route assets, and one reviewed-junction
projection cache under the same exact identity. Live start is disabled until
all three are ready, consumes that prepared runtime once, and constructs the
Core Location controller last.
Switching routes or destroying the model cancels admission, runtime, and route
preview preparation so stale work cannot publish or accumulate. The catalog
keeps the ordered coordinates of the same representative traversal used for
its metrics. The pairing task derives a single traversal for display with
the resolved endpoints. This presentation geometry has no route authority.
Starting the journey still plans the requested lap count and validates the
exact route. SwiftUI
getters never re-run `ShutoJunctionGuidanceCompiler` while driving. For spoken
navigation, `AVSpeechGuidanceOutput` resolves only an eligible explicit voice
preference or the system locale default; complete installed-voice enumeration
belongs to the parked settings surface and cannot block the first live prompt.

`run_ios_device_qualification.py` makes the first of those gates repeatable. It
accepts only one exact online physical iPhone, binds the complete App scheme to
a clean source commit, requires a zero-failure/zero-skip physical `.xcresult`,
and requires the named default whole-Shuto location lifecycle
`testWholeShutoForegroundLocationStartsAndStopsThroughCoreLocation()`
permission/live-start/App-switch UI test to pass exactly once. The test starts
the exact released live journey, verifies that planning location hands off to
the release-bound controller, presses Home, returns to the App, and requires
the same journey to remain active without a resume-required state. It hashes the result tree,
summary, test tree, and build log into a receipt without device ID, device name,
coordinates, raw traces, audio, or paths. The receipt grants only an exact
foreground-started App-switch lifecycle smoke; it deliberately keeps lock-screen
location delivery, spoken-audio continuity, field reliability,
location accuracy,
acoustic, pronunciation, road, and CarPlay authority
false.

`NavigationSession` now owns the executable runtime ordering of these pieces.
One matcher observation produces one atomic update containing matcher diagnostics,
the resulting `NavigationSnapshot`, bridge status, resolved progress when safe,
and at most one matching prompt emission. Initialization validates exact
RoutePlan, snapshot, occurrence corridor, DecisionZone, and released-guidance
bindings before accepting observations. Its raw initializer is package-only.
External adapters construct `KaidoProductNavigationRuntime` from one validated
`KaidoProductRelease`; the runtime retains that release and Route Atlas and
creates the session from the exact released RoutePlan,
`ReleasedNavigationRuntimePolicy`, corridor, DecisionZones, and guidance without
accepting independent replacements. The policy supplies the only eligible
directional entry transition, any released in-domain recovery candidates that
exist for the exact route, and legal egress options. An exact route with no
legal later rejoin remains navigable; if the driver leaves it, recovery is
explicitly unavailable instead of inventing a reversal or replacement route.
Every released recovery edge must also exist as one continuous
matcher-corridor path through the target RoutePlan edge. While recovery is
active, high-confidence observations on that exact path retain recovery instead
of being mistaken for a second deviation; reaching the bound target marks the
bypassed RoutePlan occurrences skipped and returns the actor to strict-route
navigation. Every recovery candidate must identify an exact divergence
occurrence and trigger directed edge, begin with that same edge, and rejoin a
strictly later RoutePlan occurrence. The compiled matcher corridor follows
every branch leaving the plan until it is 125 m — the widest candidate radius
plus the widest ambiguity allowance — from every route edge, so a branch
running beside the plan stays a candidate instead of leaving only the planned
edge to match. A deviation needs two consecutive fixes, no more than three
seconds apart. Each fix must lie within three accuracy radii of a reachable
off-plan edge or a traversal more than the longitudinal window behind admitted
progress. It must clear every remaining road in that window or ahead,
including the road the exit leads onto, by more than three radii and be
nearer its matched road by more than one radius. The radius is the reported
horizontal accuracy with a 5 m floor. Before the last exit choice, MEDIUM
and LOW matches need four radii of clearance to account for correlated
drift. The exit keeps the three-radius rule once either admitted progress
or the matcher reaches that choice, since the roads can part only briefly.
A fix beyond every corridor road continues a run that names a road. It starts one from the off-plan road the matcher
placed the car on in the last 30 s once 100 m from every road of the plan it
can be on, or by itself once farther from all of them than twice its
accuracy plus 120 m, and never nearer than 125 m: a car gone on past where
the corridor follows its branch, onto another expressway. Such a run names no
road, and only a fix as far continues it, so one jumped fix beside a LOST
one on the plan is no departure. Every released
detour is a corridor road, so that departure makes recovery explicitly
unavailable, with `DEPARTED_BY_UNIDENTIFIED_ROAD` as its transition trigger,
and only the destination PA's past-entry check reads the nearest
off-plan corridor road for it, because missing the entry ends the drive
whichever road beyond it the car took. Coarse fixes never count, after a
tunnel distance alone starts nothing, and near the exit a fix beyond every
corridor road continues no run. A match
farther ahead of admitted progress than 40 m/s since that progress, plus
100 m, is never admitted and restarts the matcher on progress: it is a
repeated traversal or a misplaced fix, not where the car went. The observed edge maps to its released candidate through the
candidate's path or, failing that, to the branch's first off-plan edge;
ambiguous or unknown edges remain fail-closed. The App then keeps the live
observation stream active, projects the current position onto that released
path, renders its remaining geometry, and clears recovery state at the first
admitted position at or past the bound target occurrence. An admitted position
on the plan before it retracts the deviation without skipping anything. If no
released detour exists, the stream remains active and an admitted position on a
legal later RoutePlan occurrence — the earliest traversal of a repeated road
not yet driven — resumes strict-route navigation without inventing a reversal
or destination reroute. The release gate additionally requires
every transition edge to exist in the same matcher corridor and every
consecutive pair to be an explicit successor. The transition may end
immediately before the first RoutePlan occurrence or use an exact prefix
beginning with that occurrence. The prefix form avoids inventing a long
straight virtual approach when the retained graph omits a surface predecessor;
strict-route entry requires either that exact HIGH sequence or the bounded
route-head continuity window above. The internal app now owns a foreground-only synthetic
composition pipeline and an input-disconnected SwiftUI scene. The app model
retains the `NavigationPresentationProjection` returned from the same atomic
update used for speech scheduling. SwiftUI renders only that value; it does not
recompute occurrence, movement, prompt, DecisionZone, sign, shield, lane, or
distance semantics. A later update with the same active frame and no emission
updates the display with `voice.shouldSpeak=false` and cannot replay the prompt.
The foreground-started location controller owns only source lifecycle and ordered
delivery; it feeds raw callback batches through the existing Apple adapters and
never owns matching, occurrence progress, guidance, or presentation.

`NavigationSessionCheckpoint` schema 2.0 is the process-restoration boundary.
It stores only coordinate-free reducer state and binds it to the exact product
release, navigation release, journey plan, runtime policy, network snapshot,
RoutePlan, and matcher corridor. It does not persist coordinates, matcher
posterior, partial entry-transition evidence, CarPlay connection, active
guidance frame, or an audio queue. Restoration revalidates the whole identity,
so a surface-access session cannot be reopened through the route-only runtime
initializer. It maps an interrupted entry transition back to
`APPROACH_TO_ENTRY`, disconnects CarPlay, clears speech authority, and exposes
active navigation as LOST/estimated with a pending reacquisition window. The
first otherwise-HIGH matcher estimate may seed that window but is returned as
LOW and cannot advance progress or emit guidance. Later fresh evidence must
satisfy the ordinary multi-observation reacquisition policy. The emitted-prompt
ledger remains in the checkpoint, so reconstruction cannot replay a prior
prompt. The whole-Shuto shell persists that actor checkpoint with its local
journey projection at most once per five-second observation window and always
on background transition. A new process reconstructs the same release-bound
runtime only after an explicit resume action; parked review checkpoints are
rejected instead of restoring a stale current-location origin.

`FileNavigationSessionCheckpointStore` atomically replaces one JSON file under
Application Support. The runtime panel observes `scenePhase`; inactive or
background stops current speech and saves immediately because background can
precede termination, while active resumes only future prompt delivery. A
completed journey removes the active checkpoint on the next inactive/background
lifecycle save. This panel behavior is termination recovery rather than use of
the product's background navigation capability. The target declares `location`
and `audio` background modes, and the foreground-started default live journey
sets `allowsBackgroundLocationUpdates` only while an authority-bound session is
active. The bundled synthetic release cannot construct that manager. Physical
background continuity and production process/device evidence remain Apple
boundaries.

`NavigationReleaseBundle` is the platform-light pre-runtime eligibility gate.
It keeps an active `NetworkSnapshot`, compiled `RoutePlan`, reviewed editor
catalog, `ReleasedNavigationRuntimePolicy`, `RouteMatcherCorridor`, DecisionZone
definitions, released guidance, an optional junction-view registry, and an
optional `ReleasedSurfaceAccessDefinition` in one value. The policy must bind
the same snapshot and RoutePlan and name the compiled
directional entrance and first route occurrence. Released rejoin candidates are
allowed only under `SAFE_REJOIN`, where each must stay in-domain and target a
later RoutePlan occurrence; a `SAFE_REJOIN` plan may carry none. It must also
provide at least one released egress whose exit is the compiled RoutePlan exit,
or no egress at all when the plan ends inside a PA. The bundle reuses
`NavigationSession`'s route/corridor/zone/guidance validator rather than defining
a second runtime identity policy. It additionally requires the catalog to use
the same snapshot and contain the route's directional entrance, initial edge,
and exit. `ReleasedRouteAuthoringRecipe` then proves the stronger relationship:
the exact initial edge plus every ordered movement/outgoing-edge pair, toll
domain, directional destination, occurrence ID, and repeated traversal must be
replayable through the same catalog. The recipe exposes immutable IDs for
user-submitted parked choices; it does not auto-author a route. Only a completed
session whose whole identity matches can regain the release-owned RoutePlan and
its reviewed actual distance. The bundle also requires exactly one DecisionZone
and at least one released guidance definition for every planned
junction-movement occurrence; and requires every embedded junction view to match
one released registry value exactly. Duplicate
movement zones, missing repeated-occurrence assets, unregistered views, and
orphaned views fail closed. This is release-asset integrity, not evidence
promotion: KR-D18's synthetic `ACTIVE` and `RELEASED` values do not establish
real-road eligibility.

When surface access is present, the bundle additionally requires its
`SurfaceApproachPolicy` to match the exact snapshot, RoutePlan entrance, first
join occurrence, runtime entry-transition edges, and compatible compiled exit.
It also requires a complete reviewed release-candidate provider/build identity
covering provider, adapter, engine, snapshot, dataset, manifest, build,
validation profile, and intended use. The definition is inert until
`ReleasedSurfaceAccessPlanner` proves the runtime provider carries that exact
identity, runs it, inspects every candidate, and recomputes every surface hard
gate. The package-scoped `JourneyPlanCompiler` then requires a same-snapshot
inspection with an unambiguous resolved edge sequence. A single accepted
candidate becomes ready; multiple accepted alternatives require explicit
selection and cannot inherit provider response order. The resulting
`JourneyPlan` composes around the unchanged RoutePlan; provider guidance steps
never enter released guidance authority. `KaidoProductNavigationRuntime`
revalidates the whole plan against that release before admitting it, starts a
fresh access plan at `APPROACH_TO_ENTRY`, and retains the existing ordered
entry-evidence gate for `STRICT_ROUTE`. A route-only plan remains valid, while
`RETURN_NEAR_ORIGIN` fails closed until a separately evidenced
`ReleasedSurfaceEgressDefinition` binds at least one released egress option to
an exact exit facility and reviewed ordinary-road handoff anchor. The accepted
access candidate freezes the only permitted return target from its original
coordinate, first resolved edge, and initial bearing. `ReleasedSurfaceEgressPlanner`
derives requests from that target, runs every released exit policy through a
release-bound provider, `DirectedRoadGraphInspector`, the exit-side hard gates,
and `JourneyPlanCompiler`, then applies the release-owned
`FASTEST_THEN_SHORTEST` ranking. Complete selected-path identity must begin on
the policy handoff edge and end on the frozen return edge; any expressway
re-entry, forbidden toll domain, provider/dataset drift, caller-selected
destination, or ambiguous graph binding fails closed. OSRM, GraphHopper, and
Valhalla implement the same bounded role. Provider alternatives and prose
remain non-authoritative.

The iPhone C2 demonstration exercises this product composition without
promoting it to release authority. It resolves the origin and destination with
MapKit, requests ordinary-road candidates around the selected Tomigaya outer
entrance and Hatsudai-minami outer exit, and renders the fixed audited C2 + B
occurrence sequence between those legs. Its normal map is no longer a relabeled
topology: it renders the bounded ODbL
`c2-b-20260729-geographic-route.json` database on MapKit, with pinned C2-outer,
Kasai connector, B-west, Oi connector, and final C2-outer node/way lineage plus
visible OSM attribution. The alternate overview remains Kaido-generated
topology with directional IC/JCT/PA semantics. Planning and driving are separate:
successful provider resolution enters a parked review that exposes both
ordinary-road legs and the immutable expressway choices, and only a second
explicit action starts playback. The driving lifecycle includes separate entry
and exit transitions, Kasai and Oi junction insets, an estimated-position tunnel
state, an App-inactive pause that requires explicit resume, and confirmed
termination. It is intentionally labeled `SIMULATION`; without a released C2
graph, provider identity, `JourneyPlan`, matcher corridor, and field evidence,
it cannot create a `KaidoProductNavigationRuntime`.

The C2 demonstration has a separate schema-1.0 app-private simulation
checkpoint. It stores the resolved endpoints, accepted surface candidates,
phase, step index, and ordered expressway occurrence progress in Application
Support and binds them to the exact bundled geographic-route database ID.
Relaunch restoration always enters a paused state and requires an explicit
resume; completion and confirmed ending remove the file. Decode failure,
database drift, invalid route boundaries, and explicit highway/toll candidates
fail restoration and remain visible as a recoverable UI warning. This
checkpoint may contain the user's local endpoint coordinates, is never bundled,
tracked, exported, or treated as matcher evidence, and cannot create released
navigation authority.

The completed return `JourneyPlan` fixes one exact egress option, and runtime
configuration filters Finish behavior to that option instead of asking
`EgressPlanner` to choose another released exit. `FINISH_DRIVE` activates the
legal egress and enters `EXIT_TRANSITION`. `NavigationSession` enters
`SURFACE_EGRESS` only after the compiler-retained
`SurfaceEgressMatcherCorridor` and its separately scoped matcher resolve two
fresh HIGH, non-simulated observations to the exact first surface occurrence
with valid heading and increasing along-edge progress. The corridor retains
graph geometry per ordered occurrence; repeated directed edges share exact
geometry but keep different occurrence IDs. The first fix is pinned to
occurrence zero, and later fixes may move only forward, so geometry cannot skip
to a later repeated traversal. The Core Location adapter receives the complete
release/runtime context and mints evidence; it neither shares the expressway
matcher session nor infers identity from a fix. The actor independently checks
product, navigation, journey, runtime-policy, snapshot, RoutePlan, egress
option, exit, handoff anchor, corridor, occurrence, edge, time, confidence,
heading, simulation provenance, and progress before changing phase. Partial or
rejected evidence is not checkpointed and cannot be supplied by UI state.
KR-S20 executes this boundary with synthetic geometry. App enrollment remains
blocked on real graph/provider output, physical-device profiling, and held-out
field reliability evidence.

Surface-egress calibration is a separate evidence domain from expressway
matching. `SurfaceEgressMatcherCalibrationScope` binds the complete product,
navigation, JourneyPlan, runtime-policy, graph, selected provider candidate,
egress, handoff, corridor, occurrence, algorithm, configuration, device, and
explicit field-transport identity. `CoreLocationSurfaceEgressMatcherCalibrationSession`
owns a fresh `CoreLocationObservationAdapter`, `SurfaceEgressMatcherSession`,
and in-memory recorder; it measures that exact pipeline in callback order and
never consumes the live expressway matcher posterior. Raw coordinates remain
only in `SurfaceEgressPrivateTrace`. The public schema-1.1
`SurfaceEgressMatcherCalibrationReport` contains scalar counts, p95 timings,
the exact evaluator floor and budget, and reliability bins but no observation,
device, mount, or head-unit detail. The evaluator rejects mixed scopes and
collection methods, gives any incorrect HIGH edge or occurrence priority over
every other gate status, and prevents synthetic or software-simulated samples
from satisfying the held-out field floor.
`SurfaceEgressMatcherCalibrationArtifactAuthor` accepts exact private trace
bytes and one exact-scope, independently reviewed private annotation set. It
hashes those bytes into a coordinate-free schema-1.0 artifact, retains only an
opaque reviewer identity and scalar review summary, and hard-codes both
navigation authority and release approval to false. Independent validation
requires the same private bytes and re-runs the evaluator; standalone structure
validation never substitutes for that private replay. These types are
profiling infrastructure, not App enrollment, field evidence, confidence
qualification, or release approval.

`NavigationReleaseArtifact` schema 6.0 is the Codable distribution envelope for
those runtime inputs. It adds a stable release identity, release time,
editor-catalog identity, a complete locale-exact editor presentation catalog,
and a source registry with HTTPS locations, pinned SHA-256 values, checked
dates, licences, and explicit asset roles. Exactly one `RELEASED` evidence
record must cover the editor catalog, editor presentation, runtime policy,
matcher corridor, every DecisionZone, every guidance prompt, and every junction
view, plus the optional surface-access and surface-egress definitions when
present. Unresolved
or unused sources, missing or orphaned evidence, duplicate asset identities,
role mismatch, junction-view provenance drift, and evidence checked after the
release date fail closed.
`NavigationReleaseArtifactCodec` validates on encode and decode, and the
resulting `NavigationRelease` always contains a freshly validated
`NavigationReleaseBundle`; decoding never bypasses runtime identity checks.
`NavigationReleaseDraft` separately carries the immutable reviewed runtime
assets, while `NavigationReleaseAuthoringConfiguration` carries explicit release
identity and provenance. `NavigationReleaseAuthor` derives the current artifact
schema, retains both inputs unchanged, and must construct a valid
`NavigationRelease` before the CLI may create an output. It exposes no synthetic
or evidence-promotion switch. KR-D25 proves authoring, version, and provenance
boundaries with synthetic values only.

`RouteAtlasRelease` is the separate renderer-neutral map-integrity gate. Its
`RouteAtlasTopologySlice` is the separately released, dated graph truth for
exactly the network coverage that may be visible. `RouteAtlasDefinition`
contains normalized
north-up layout nodes and paths, but every layout node and topology edge must be
covered exactly once, every path endpoint must agree with the bound topology
nodes, and every rendered successor set must be an exact translation of the
reviewed graph, with one unique route-entity identity per topology edge.
Geometry contact never creates a connection. The definition contains no
independently authored display labels; future route shields and names must
resolve from separately released metadata bound to the same snapshot.
Every topology and layout evidence ID must resolve through a decoded
`RouteAtlasSourceRegistry` record with an explicit topology/layout role,
authority, HTTPS source, content SHA-256, checked date, and licence identifier. Unresolved,
duplicate, invalid, or role-mismatched source records fail closed. The complete
network snapshot, RoutePlan, source registry, topology slice, and definition are
Codable as a versioned `RouteAtlasReleaseArtifact`; decoding never bypasses the
same release validator. `RouteAtlasReleaseDraft` carries the exact reviewed
snapshot, RoutePlan, topology, layout, and occurrence bindings without
evidence. `RouteAtlasReleaseAuthoringConfiguration` separately carries the
source registry plus topology and layout release evidence.
`RouteAtlasReleaseAuthor` derives the current artifact schema, retains those
inputs unchanged, and must construct a valid `RouteAtlasRelease` before the CLI
may create a new non-overwriting output. It exposes no synthetic or
evidence-promotion switch.
Every RoutePlan occurrence has its own binding in exact RoutePlan order, while
repeated occurrences may intentionally reference the same schematic segment.
Snapshot drift, missing or extra coverage, an invented connection, incomplete
occurrence binding, or anything short of released dated topology and layout
evidence fails closed. KR-D19 executes an invented-connection rejection with
synthetic data, while KR-D28 executes the authoring/schema boundary. This gate
proves internal
consistency only; the repository still has no released real Shuto topology slice
or reviewed production atlas layout.

`KaidoProductReleaseArtifact` schema 6.0 is the outer distribution envelope a
product build must consume. It embeds the complete navigation and Route Atlas
artifacts plus an explicit `runtime_use` declaration rather than referencing two
mutable release names. `KaidoProductRelease` first
revalidates both nested gates, then requires exact `NetworkSnapshot` and
`RoutePlan` equality and a finite positive actual route distance. Its release
time cannot precede the nested navigation release or any Route Atlas source,
topology, or layout evidence. Finally, every editor-catalog initial edge,
incoming approach, movement, and outgoing edge must resolve to one unique
`routeEntityID` in the released atlas topology slice.
Coverage is over the whole released editor catalog, not only the occurrences in
the active RoutePlan. `KaidoProductReleaseArtifactCodec` validates on encode and
decode, and `kaido-release validate-product` exposes the same boundary to build
automation. KR-D26 proves that independently valid synthetic artifacts remain
product-blocked when this cross-artifact coverage is incomplete. The same
scenario then attempts `PRODUCT_NAVIGATION_RUNTIME_CREATED` and proves that the
failed release yields no partial runtime release identity. A focused positive
unit test proves that a valid joint release supplies one exact runtime
composition and that its released policy supplies executable Finish egress
without an adapter-authored default. KR-D27 proves that structural validity is
not sensor authority: synthetic releases must disable live input, mixed
synthetic/released-road source scopes fail closed, and a released-road release
with live input disabled remains valid without minting authority. Only a fully
validated `RELEASED_ROAD + FOREGROUND_WHEN_IN_USE` release can construct
`KaidoForegroundLiveInputAuthority`. Its six-part runtime identity and token
initializers are package-only, so application adapters can compare and consume
the authority but cannot invent it.

`KaidoProductReleaseAuthor` is the production assembly path into that outer
envelope. It receives the two complete artifact values and explicit versioned
release metadata, validates each nested gate independently, retains both inputs
unchanged, fixes runtime use to `RELEASED_ROAD + FOREGROUND_WHEN_IN_USE`, and
then re-runs the complete joint validator. Configuration cannot opt into a
synthetic scope or disable live input, so an unchanged preview artifact fails
the production command. `kaido-release build-product` encodes only the validated
result, creates a new file atomically, and refuses overwrite. Passing assembly
does not establish that a licence or evidence label is true and does not replace
independent provenance review, the App-catalog digest/role gate, or
physical-device qualification.

The iPhone distribution boundary adds `BundledProductReleaseCatalog` in front of
the product codec. Its compile-time descriptors pin a safe bundle resource name,
extension, SHA-256, expected release ID, and an explicit demo or foreground
role. Hash verification precedes decode. The decoded runtime-use declaration
and codec-minted authority must then match the descriptor role; manifest text
cannot promote synthetic evidence. Duplicate resources, duplicate release IDs,
missing or corrupt assets, and identity or role drift block catalog
construction.

`AppBundleReleaseStagingAuthor` is the package-time bridge into this boundary.
It accepts only a production-decoded foreground product, optionally revalidates
multiple independently complete exact-product guidance-audio releases, retains
all artifact bytes,
optionally pins public Ed25519 pre-drive evidence update trust roots and one
exact credential-free HTTPS JSON endpoint, and derives the shared descriptor
values and per-resource audit hashes.
`kaido-release prepare-app-bundle` writes those resources plus a generated
compile-time descriptor into a new atomic staging directory. It refuses
synthetic products, partial audio input, unsafe names, duplicate selection IDs,
release IDs, or resources,
invalid or duplicate trust keys, an endpoint without trust, unsafe endpoint
syntax, and existing output. Private signing keys are never staging inputs. A
maintainer must still review and explicitly enroll the
generated static symbol in the App manifest; no runtime scanning or automatic
promotion is introduced.

The retained release-backed Debug/regression journey exposes only foreground
releases. When any exist,
`ReleasedProductRouteAuthoringModel` replaces the synthetic editor and lets the
user select one catalog entry and submit each release-owned recipe choice.
`ReleasedRouteEditorAdapter` retains occurrence identity, and compilation must
equal that release's whole `RoutePlan`. Review becomes available after that
exact compilation. The user may then select one canonical
`ShutoVehicleClass` and one independent `ShutoPaymentMethod` for current toll
information; the provider
receives a `PreDriveReviewSession` bound to that exact RoutePlan, snapshot,
class, and payment method. Its evidence envelope and every quote must match.
Only matching information may be presented as current, but missing or expired
information does not own route authority. A current known closure or planned
conflict still blocks the explicit user-start action.
The action constructs
`ProductNavigationRuntimeModel` from the selected entry, reuses the codec-minted
live-input authority, and enters the navigation stage without starting Core
Location. A second explicit action starts foreground location only after actor
activation and When In Use authorization. Runtime construction failure stays in
pre-drive review; route invalidation or a newly admitted current closure
terminates an active runtime. Ending navigation stops input and speech, removes
the active checkpoint, and returns to review. Its retained catalog carries one
foreground K7 release and one synthetic demo; neither is the default
whole-Shuto delivery route. The foreground entry carries one dated, hash-bound K7
pre-drive bundle with all ten canonical vehicle/payment profiles. It admits
current-information presentation only within that bundle's exact validity
window, becomes a stale-information warning after expiry, and never substitutes
the demo or its synthetic review for the released route.

`RouteAtlasContextBundle` is a separate, permanently non-authoritative layer for
full-network geographic recognition. Its only accepted navigation role is
`CONTEXT_ONLY`; it exposes source-derived display paths but no directed edge,
successor, occurrence, junction movement, route selection, current-position, or
realtime semantics. A separately decoded source record must resolve the exact
source-reference ID, HTTPS locations, archive SHA-256, ISO dates, current-state
usage scope, CC BY 4.0 identifier, attribution, and transformation disclosure.
The context definition also fixes one north-up local equirectangular projection,
normalized unit-square coordinates, exact selected-feature/path/vertex/route-name
counts, unique source-feature/part identity, and finite in-bounds points.
Promotion to navigation authority, source drift, missing attribution, projection
drift, coverage drift, or geometry drift fails closed. KR-D20 executes the
authority boundary with synthetic data.

The first tracked context artifact is reconstructed directly from the checksummed
MLIT National Land Numerical Information N06-2025 archive. It uses only
current-state records (`N06_003 == 9999`), designated urban expressways
(`N06_008 == 5`), and route names beginning with `首都高速` plus the separately
operator-reconciled `高速横浜環状北西線`; all selected multiline parts and
vertices are retained without simplification. The importer
requires the source-declared JGD2011 `EPSG:6668` CRS before projection. The pinned
archive produces 86 source features, 86 paths, 3,584 vertices, and 26 route
names, with one provisional-use path retained and visibly distinguishable.
Those 26 names are source metadata, not released display labels. Twenty-five
operator route names match directly. Feature 1414 / record `EA02_373001` names
its Yokohama Kohoku-to-Aoba geometry `高速横浜環状北西線`; one current,
checksummed operator-page reconciliation maps that bounded feature to K7
Yokohama Northwest for recognition only.
Its source reference date is 2025-12-31. The operator's 2026-07-01 Navi Map is
a later currentness review source, not copied presentation data and not proof of
directed topology. `kaido-atlas validate` checks the decoded source/context
bundle, while the Python builder verifies the raw ZIP checksum before producing
the artifact. None of these checks releases a real Kaido topology slice.

The first real-source directed candidate covers K7 Northwest up from the exact
Yokohama Aoba entrance identity to the Yokohama Kohoku exit identity. It reverses
the source-order MLIT feature 1414 geometry into RoutePlan order and preserves
all 38 vertices. Four dated, checksummed MLIT/operator sources resolve the
bounded corridor and facility movements. Both topology and layout remain
`OFFICIAL_CHECKED`: the source geometry has no carriageway, ramp, or
legal-successor identity, operator diagrams are not distributable Kaido layout
assets, and production-layout, field, and realtime reviews remain open. KR-D21
executes the requirement that this candidate fail release with only the two
unreleased-evidence issues.

The next candidate introduces an ODbL-isolated, snapshot-bound directed data
slice rather than promoting the MLIT centerline. The pinned Geofabrik Kanto
2026-07-21 PBF yields a continuous 13-way one-way chain from the Yokohama Aoba
toll-plaza split, through the K7 Northwest up carriageway, to the Yokohama
Kohoku exit terminal. The topology also retains one immediate alternative at
each operator-reviewed decision: continue onto K7 Yokohama North instead of the
first exit branch, or continue to Daisan-Keihin instead of Yokohama Kohoku exit.
The source-bound facility checks also retain the Aoba incoming/non-route split
and all three motor-road successors at the Kohoku terminal. Two are named
one-way `川向線` ways; OSM way `776884422` is an unnamed `tertiary` way
without an explicit `oneway` tag. Yokohama's 2020 opening notice identifies
the broader Kawamuki corridor as municipal Higashikatacho Route 342 and the
temporary passage then used inside the land-readjustment area. A 2023 City
Council resolution later recognizes Higashikatacho Routes 354 through 358
inside the completed replotting area, but the area-level reference map does not
uniquely map the target OSM way to one route. The online recognized-route map is
dated 2026-07-03. A 2026-07-25 browser inspection selected the exact three
source-adjacent features and displayed the southern feature corresponding to
way `776884422` as `東方町第356号線`, while the two east-west successors displayed
as `高速横浜環状北西線`. Yokohama states that online material is not proof and
directs latest legal-record review to its counter, so this narrows the exact
counter request without establishing the way's current legal-record identity,
physical status, legal direction, or permitted exit movement. The derivative
database preserves
257 route and alternative nodes, complete selected-way tags, parent PBF and
bounded-extract hashes, extraction bounds, OSM timestamp, and reconstruction
tooling. Its 13 route occurrences, 15 topology
edges, and 15 layout segments pass internal identity and successor validation.
A separate deterministic audit compares the complete source adjacency at 14
entry, route, divergence, and exit checkpoints. The pinned extract yields 19
outgoing successors and no applicable turn-restriction relation. This proves
source translation completeness, not road legality: the third surface way has
an official historic identity but no current road-level direction or
permitted-movement review. The coordinate-free field-review validator requires
four current, lawfully passenger-collected, hash-bound checkpoints, an
independent reviewer, an exact privacy allowlist, and no more than 31 days of
validity. It refuses completed in-repository manifests outside ignored
`research/`, exposes no raw media or location in its report, and still grants
no Route Atlas release authority.
The separate exact road-register validator accepts only a current map-66 record
obtained at the City of Yokohama Road Survey Division counter. It requires a
hash-bound private record, explicit comparison of all three exit-terminal OSM
successors, selection of exact way `776884422`, independent review, and a
coordinate-free report. Online map inspection, map 67, historic corridor
identity, raw copied geometry, and a nonexact mapping cannot satisfy it.
The dated readiness package binds exact topology and layout release-review
records. Schema 2.0 scopes the first candidate to the exact
Yokohama Kohoku exit handoff: the terminal expressway occurrence is retained,
all three ordinary-road successors are excluded, and no `SURFACE_EGRESS` is
released. The current road-register and field findings remain separate future-
scope gates for any later surface-egress expansion; they are neither required
nor treated as satisfied for this exit-only topology review. A layout approval
depends on the current topology approval and must use a different reviewer.
Each approval is valid for at most 31 days. Evidence state and review approval
are conjunctive: changing a candidate to `RELEASED` without the matching
current approval cannot satisfy the readiness gate. The generated candidate
continues to carry two `CANDIDATE` states so deterministic rebuilds and
KR-D22/KR-D23 remain negative controls. On 2026-07-27, different independent
reviewers approved the exact exit-only topology and layout. A deterministic
input builder projects immutable candidate content into a draft and derives a
separate authoring configuration whose two `RELEASED` evidence dates match
those approvals. The resulting schema-1.0 Route Atlas artifact passes
`kaido-atlas validate-release`. It still grants no navigation, realtime, or
surface-egress authority.

The first Kaido-owned K7 schematic candidate replaces raw source geometry only
in the layout definition. It covers the same 15 topology edges, preserves both
expressway divergences and all 13 occurrence bindings, and carries a separate
Apache-2.0 layout source record. The renderer visibly terminates at
`osm.node.7473451738`; none of the three adjacent surface ways is present in
the layout. KR-D24 proves that the candidate artifact has no structural release
issue beyond the two intentional candidate evidence states. The subsequent
independent layout approval and final authoring artifact release only this
renderer-neutral exit-handoff Atlas; they do not grant surface-movement or
navigation authority.

The local environment observed on 2026-07-22 is Xcode 26.3 with Swift 6.2.4.
That is a development fact, not yet the minimum deployment target.

## UI and rendering direction

### iPhone

- SwiftUI owns route discovery, pre-drive review, guided customization, settings,
  evidence status, and the driving shell.
- The Shuto overview is a custom renderer, initially implemented with
  SwiftUI `Canvas`/`Path` or a shared Core Graphics renderer. It is not a MapKit
  geographic map.
- The persistent frame is deliberately dual-layer: source-derived geographic
  context establishes the recognizable full-network shape, while released Route
  Atlas data may become selectable or carry RoutePlan occurrence state only
  through a validated `KaidoProductRelease`; a standalone `RouteAtlasRelease`
  has no navigation or editor authority.
- This renderer is the persistent `Route Atlas` for the supported Shuto slice,
  not a decorative preview. Its system and route views keep a stable north-up
  frame so the driver can retain network context. An approach-aligned
  `JunctionViewDefinition` inset may expand near a reviewed decision, but it
  does not rotate, replace, or become the authority for the atlas.
- The schematic may simplify distance and dense junction spacing, but it
  preserves the recognizable relative geography of the released Shuto slice:
  central and outer route structure, radial corridors, the Bayshore axis, Tokyo
  Bay, and the Tokyo-to-Yokohama relationship. Kaido generates this geometry
  from its own reviewed data and styling; operator map images, labels, and
  artwork are evidence references, not distributable presentation assets.
- The atlas is derived from the active versioned network snapshot and
  `RoutePlan`. It distinguishes the current occurrence, passed and future
  occurrences, repeated traversals, recovery and egress paths, and
  released-versus-context-only topology. Unsupported or unreleased corridors
  cannot appear selectable or look equivalent to released navigable coverage.
- `RouteAtlasJourneyProjector` now implements the release-to-renderer boundary.
  It accepts only one validated `RouteAtlasRelease` and an optional exact
  actor-owned `NavigationSnapshot`, validates the completed/current/pending/
  skipped occurrence partition, and emits immutable context segments, ordered
  occurrence tracks, repeat ordinals, and adjacent source attribution. Before
  actor activation all occurrences are `PLANNED`; afterward the renderer
  receives only `PASSED`, `CURRENT`, `FUTURE`, or `SKIPPED`. Identity or order
  drift blocks the overlay. The projection carries no coordinate and cannot
  authorize or imitate a measured-position marker.
- Phone and CarPlay receive the Route Atlas value from an already validated
  `KaidoProductRelease`; renderers never infer connectivity from line
  intersections or author an alternate successor graph. Before a real joint
  product release exists, concept compositions must be marked
  topology-unverified and not for navigation.
- The retained internal release-backed Debug scene sequences Route Atlas,
  parked authoring,
  pre-drive review, and a locked navigation stage through
  `KaidoProductJourneyModel`. This coordinator owns presentation stage only. It
  selects the synthetic preview editor only when the catalog has no foreground
  release. Otherwise it observes release-owned authoring and separately admitted
  pre-drive information. Route invalidation returns to authoring and terminates
  an active runtime; missing or expired dynamic information remains a warning,
  while a current known closure or planned conflict blocks start. The
  coordinator cannot convert a structurally valid synthetic or mismatched
  release into navigation authority. The former all-panel evidence workbench
  remains a launch-only internal surface.
- The App owns one persisted interface-locale environment with exact Japanese,
  Simplified Chinese, and English copy. The selection is visible in the default
  whole-Shuto journey and retained release-backed surfaces. It changes atlas,
  entrance explanation, parked editor, pre-drive review, voice setup, and
  released-navigation chrome immediately. It does not mutate
  the separately persisted guidance-voice locale, reinterpret RoutePlan values,
  translate evidence codes, or replace release-owned editor and guidance
  catalogs. Synthetic entrance and editor labels must be complete in all three
  locales before the preview model initializes; production labels remain a
  release gate.
- A precise vehicle bead requires fresh route-resolved evidence. Degraded,
  ambiguous, tunnel, or stacked-road positioning renders an honest segment or
  uncertainty halo rather than a falsely precise point.
- The bounded surface access and egress screens use MapKit for geographic
  context and render accepted provider geometry as overlays. In a foreground
  live drive the app projects the current fix onto that bounded polyline,
  rejects a fix outside the accuracy-scaled corridor, advances its current
  step instruction, and passes every access fix to the release-owned entry
  adapter, whose route-head test decides entry wherever the provider's leg
  ends. Provider steps remain ordinary-road
  presentation: they cannot mutate the exact `RoutePlan` or grant expressway
  occurrence authority.
- The persisted connection preference defaults to `PREFER_HIGHWAYS`. Under
  it, loops and tours admit nearby connecting-expressway entrances after the
  same direction and ordered-anchor checks; `AVOID_HIGHWAYS` offers entrances on
  the chosen course only. The preference chooses entrances and nothing else.
  Connecting legs never use expressways (owner decision 2026-10-12): an
  expressway leg would guide through junctions Kaido has not reviewed and add a
  second toll outside the quoted band. Every MapKit access, egress, and live
  connecting-leg reroute request therefore avoids highways and tolls, and the
  resolver selects an ordinary-road alternative when one exists, otherwise the
  available route. An access leg ends on the entry ramp itself, which MapKit
  flags as a toll or highway segment even under avoidance: a 2026-10-12 probe
  of 16 entrances returned only flagged routes for 6 of them, so rejecting
  flagged routes outright would make those entrances unreachable. Among alternatives no more than 15 percent slower than the
  fastest, capped at eight additional minutes, it keeps the bounded
  fewer-maneuvers selection. Neither setting mutates the selected `RoutePlan`.
- A junction inset is drawn from `JunctionViewDefinition` with a Kaido-owned
  vector renderer. SwiftUI must not retain or reproduce third-party junction
  artwork. The internal iPhone renderer now maps normalized path points and
  left-indexed lane values directly from one synthetic definition; it does not
  infer a path from labels or create a CarPlay scene.
- Complex authoring is disabled while moving.
- SwiftUI renders `ExpertRouteEditorSnapshot` and submits stable reviewed choice
  or lap-candidate IDs. `KaidoRouting`, not the view tree, owns the current
  incoming approach, legal movement set, reviewed closed-sequence matching,
  fresh occurrence creation, grouped parked undo, and explicit exit completion.
  A release may provide a validated `ReleasedRouteAuthoringRecipe`;
  `ReleasedProductRouteAuthoringModel` resolves its locale-complete option and
  current step, but the UI still submits each choice and cannot promote a
  partial or alternate authored route back into the exact released RoutePlan.
  KR-U01 and KR-U02 execute this pure boundary; the currently bundled SwiftUI
  editor still uses a synthetic catalog and does not release real Shuto
  authoring data.
- A freehand gesture is only adapter input. `ParkedCorridorResolutionSession`
  accepts a geometry match only when its snapshot, RoutePlan, current decision
  point, and candidate choice values still match `ExpertRouteEditorSnapshot`.
  Zero or one matches never author a route automatically; multiple matches
  require an explicit parked choice. Resolution returns one reviewed choice,
  which must still pass through `ExpertRouteEditorSession` with fresh occurrence
  IDs. KR-U03 and the internal synthetic Canvas execute this boundary without
  implementing production snapping or layout matching.
- The pre-drive adapter consumes only the compiled exact RoutePlan. A
  same-snapshot reviewed-distance catalog may populate actual distance by
  walking ordered occurrences. `PreDriveReviewEvaluator` then binds a separately
  dated evidence set to an independently constructed `PreDriveReviewSession`
  containing the exact snapshot, RoutePlan, canonical Shuto vehicle class, and
  independently selected ETC or cash path. The evidence envelope must match
  before every tariff record is validated, and exactly one `ACTIVE` version is
  selected. A provider cannot drift its envelope and every quote together to
  another profile; one proposed or retired quote for another class or payment
  path also rejects the whole evidence set.
  Tariff and passage evidence remain session inputs rather than versioned
  product assets. `PreDriveEvidenceBundle` now provides the first operational,
  non-network provider: a separately hash-pinned schema-1.0 manifest binds the
  exact product/navigation/snapshot/RoutePlan identities, reviewed tariff and
  passage sources, one vehicle/payment profile per record, and an exclusive
  runtime expiry. The App catalog decodes it only beside the matching foreground
  product, and the released authoring model resolves it at the current time by
  default. Missing, not-yet-valid, expired, or unlisted profiles fail closed as
  current information and cannot reuse another record, but do not revoke the
  independently validated RoutePlan.
  `PreDriveEvidenceBundleAuthor` now constructs that manifest from a
  release-authority-free reviewed draft plus separate release metadata. The
  exact product supplies product/navigation/snapshot/RoutePlan and
  entrance/exit identity, while each record supplies its vehicle/payment
  profile once; neither can be overridden per quote. The production CLI fixes
  scope to `RELEASED_ROAD`, requires codec-minted foreground authority, and
  writes no output before the whole bundle gate passes.
  `PreDriveEvidenceUpdateCodec` adds a signed refresh boundary without changing
  product or RoutePlan authority. It signs exact validated manifest bytes with
  Ed25519 and verifies a domain separator, key ID, SHA-256, compile-time public
  key, exact foreground product, and the whole evidence bundle. The parked App
  supports manual local import and an explicit refresh from one compile-time
  pinned, credential-free HTTPS JSON endpoint for the selected product. The
  bounded transport rejects redirects, final-URL drift, credentials, cookies,
  caches, non-200 or non-JSON responses, and oversized envelopes; it cannot
  bypass codec validation. The App rejects rollback and release-ID reuse,
  persists before publishing, and re-verifies on restoration. A future bundle
  cannot activate early, and once effective it cannot fall back to older
  profiles. Endpoint changes, trust rotation, or revocation still require an
  App release. Until a live authority contract exists, the evaluator rejects
  `REALTIME_CONFIRMED_PASSABLE`; realtime-unconfirmed stays neutral.
  SwiftUI renders the resulting KR-U04 projection and cannot derive one distance
  from the other. `ReleasedPreDriveReviewAdapter` exposes the same evaluator for
  one validated joint product release. Its evidence remains a separate
  current-session input; missing or identity-drifted evidence cannot fall back
  to the internal synthetic review. The journey shell exposes review after the
  exact release-owned RoutePlan compiles. It labels missing or expired dynamic
  information without treating it as current, and it may display the last
  bundled checked value as stale. Route invalidation demotes the shell back to
  authoring; a current known closure or planned conflict blocks start and
  terminates an active runtime. The checked foreground K7 descriptor contains
  one dated, hash-bound evidence bundle whose expiry no longer revokes route
  authority. A future operator-backed live refresh still requires independent
  authority, freshness, data-use, and failure-policy review.
- A synthetic language-preview adapter independently selects the interface and
  guidance-voice locales from one validated `GuidanceFrame`. It renders the
  Japanese sign target and route shield unchanged beside localized explanatory
  text. It supplies no prompt emission and therefore has no speech authority.
  KR-U05 and KR-U11 cover this adapter boundary; the App applies the independent
  interface preference to its app-owned chrome, while
  internal-workbench localization and pronunciation review remain pending. The
  separate product-runtime adapter
  exercises the implemented speech scheduler and Apple output lifecycle without
  allowing this text preview to speak.
- A synthetic driving-surface adapter executes stale LOW location evidence and
  Finish drive through `NavigationEngine`, then renders only the resulting
  `NavigationPresentationProjection`. SwiftUI maps `MEASURED`, `ESTIMATED`,
  realtime-unconfirmed, moving DecisionZone editing lockout, and the selected
  egress exit to explicit visual states without upgrading evidence or selecting
  an exit. KR-U06, KR-U07, KR-U08, and KR-U12 cover this local adapter boundary.
  A fourth state invokes `NavigationEngine.connectCarPlay()` and proves KR-U10
  surface ownership plus KR-U14 shared junction-view identity. Both projections
  retain one occurrence, prompt, distance, maneuver, lane preparation, sign,
  shield, and definition; only `isPrimarySurface` changes. The iPhone labels
  this as fixture-only and has no `CPMapTemplate` or CarPlay scene. The panel is
  not an active `NavigationSession` or released-route renderer. KR-U09 adds
  localized assistive semantics to that same projection, a 4.5:1 tested
  critical text contrast floor, non-color selected-path and preferred-lane
  cues, and a single-column accessibility Dynamic Type layout. Local XCUITest
  covers standard and AXXXL Simulator sizes; it is not full-app, device, or
  CarPlay accessibility qualification. The separate joint-product runtime panel
  now uses one actor-returned projection to render its iPhone driving surface and
  corresponding CarPlay/voice identities. Its fixed synthetic input control is
  an internal adapter proof, not a second navigation state or live input source.

### CarPlay

- Use the navigation entitlement and a `CPMapTemplate` root.
- Draw the base map or schematic in the CarPlay window; use CarPlay templates for
  interaction, route preview, maneuvers, lane guidance, and alerts.
- CarPlay keeps the same north-up `Route Atlas` state as the phone, with more
  space assigned to the map and the next-decision overlay. It does not create an
  independently rotating map, occurrence cursor, or recovery path.
- A dedicated CarPlay adapter consumes the same `GuidanceFrame` as the phone. It
  cannot contain its own progress, recovery, or route-selection logic.
- On supported system versions, the adapter renders the shared normalized
  junction definition into `CPManeuver.junctionImage` and CarPlay lane guidance.
  It must fall back to the same maneuver, sign, and route-shield text when those
  presentation APIs are unavailable; it cannot source missing lane data from
  MapKit narration.
- Connecting or disconnecting CarPlay changes only the active presentation
  surface. The shared `NavigationSession` retains the RoutePlan, current
  occurrence, confidence, recovery state, and emitted-prompt ledger. Disconnect
  falls back to iPhone presentation without requiring a phone touch or replaying
  an already emitted prompt.
- Do not depend on iOS 27 route-sharing or new panel APIs for the first slice.
  They may be added later behind availability checks.

Apple's CarPlay sample explicitly lets a navigation app draw a custom map while
`CPMapTemplate` supplies the interaction overlay. This supports the topology-map
direction without requiring an Apple base map on the CarPlay surface.

The pure Swift lifecycle and presentation scenarios prove this ownership
boundary only. CarPlay entitlement, scene connection order, audio routing,
simulator rendering, termination timing on a physical device, and wired/wireless
head-unit behavior remain platform integration and field-test gates.

## Routing responsibilities

### Strict Shuto route compiler

The compiled route is an ordered occurrence sequence. It is constructed from
exact directional facilities and legal movements, not from a list of coordinates.

Compilation is deterministic:

```text
template or expert choices
→ resolve exact network snapshot
→ validate reviewed route components in directional order
→ expand each legal movement or reviewed lap template
→ assign fresh, collision-free occurrence IDs
→ validate closures, PA, boundaries and evidence
→ attach guidance and recovery anchors
→ emit immutable RoutePlan
```

No shortest-path algorithm may remove an explicit lap, movement, road, or PA.
For a manually authored route, compilation is validation and expansion rather
than route optimization.

Circuit names are presentation metadata. For example, a reviewed practical C2
circuit retains its separately modeled B edges and the exact movements at both
route boundaries. Likewise, `toll_domain_id` is carried per occurrence and
checked before the plan becomes executable. Unknown classification is not
silently treated as the current domain.

Curated template generation may later use a bounded depth-first or beam search
over legal movements. Its objective is to satisfy explicit route constraints,
not to minimize arrival time.

### Entrance recommendation

Use a two-stage algorithm.

1. Hard filter exact entrance direction, payment/vehicle constraints, known
   restrictions, allowed toll domains, released transition evidence, and legal
   reachability to an allowed join occurrence.
2. Rank the survivors with a documented score or Pareto ordering over surface
   ETA, last-500-meter complexity, Shuto lead-in, route difficulty, exit policy,
   and evidence freshness.

The surface provider supplies candidate geometry and ETA. It does not decide
that a facility is compatible.

The iPhone route-choice adapter executes that boundary as a complete-set
comparison. It evaluates access and egress concurrently for each already exact
`ShutoRouteRecommendation`, retains each `RoutePlan` byte-for-byte, and replaces
only the surface component of its ranking score. All candidates must resolve
before provider metrics can reorder the row or appear as full-journey
comparisons. Partial provider results may be cached for the selected journey,
but they cannot be compared against unresolved candidates. MapKit is the
default no-extra-credential implementation; other providers enter through the
same surface boundary after account, licence, and executable qualification.

`SurfaceApproachPolicy` is the provider-neutral release shape for those hard
filters. Private entrance fixtures can project into it for bake-off execution,
but a product release must carry and evidence the policy independently. The
compiler compares the full directed anchor, entrance, selected first
occurrence, provider identity, exact inspection snapshot, and optional
snapshot-bound selected-path evidence. It preserves repeated resolved edges and
cannot alter the Shuto RoutePlan.

The routing result exposes one structured `EntranceRecommendationSelection`
with exact facility, target carriageway, join occurrence, ETA, straight-line
distance rank, and stable hard-filter reasons. Rejected candidates retain their
reason codes. KR-U13 requires the iPhone adapter to render those values without
re-ranking candidates or inferring direction from display labels. The internal
implementation uses a synthetic set bound to the parked editor; live location,
provider routing, and released entrance evidence remain separate gates.

### Deviation recovery

Recovery is a constrained multi-target search from the observed road state to a
set of later occurrences in the active route plan.

For the small Shuto graph, use Dijkstra or A* without contraction preprocessing.
Evaluate a vector cost lexicographically:

```text
hard invalidity                         must equal zero
unreleased movement or external exit    must equal zero
number of required route occurrences lost
decision-zone risk and short-weave load
recovery distance
recovery expected time
```

Search only a bounded future-occurrence horizon. Keep every feasible result with
its chosen occurrence ID, skipped occurrences, evidence state, and added path.
The selected plan never becomes an A-to-B destination route.

If no released rejoin exists, return `NO_RELEASED_REJOIN`. A separate safe-egress
policy may then mark the original route interrupted.
With no released rejoin, an admitted fix on a later occurrence of the plan
rejoins it (`EXACT_LATER_ROUTE_OCCURRENCE_REACQUIRED`). A road the car drives
off the plan can cross a later pass on another level, outside the corridor,
where the crossing fixes match the pass with nothing off the plan to compete.
So a fix whose known course does not run along the matched edge is not
admitted for that rejoin; without a course it rejoins as before.

### Finish-drive egress

Precompute eligible egress paths for loop occurrences using reverse shortest-path
search from exact exit facilities. Runtime `FINISH_DRIVE` selects the next legal
option consistent with the accepted return policy. It never reverses the graph or
unlocks an arbitrary exit connector.

`NavigationSession` recognises the released exit itself. The exit side
starts after the plan's last choice of road: the last occurrence whose
predecessor has any other successor, a road the plan drives on another pass
included, since a route can end beside its own start. Once admitted
progress, or the matcher's own placement, is past that choice, it needs
three consecutive accurate fixes, no more than three seconds apart, that
match no corridor road within the exit's coverage less four times the fix's
accuracy, or lie on a road reached only through the terminal edge. Each
must also lie at least four times its accuracy from every other corridor
road, earlier passes of the plan included. A fix off every corridor road
must also lie nearer the exit than any other place the car could have
left the expressway by, the same places the unplanned-exit handover
weighs: past Komatsugawa a street beyond Ichinoe's exit link stays as far
from the planned exit as that link's end. In `ROUTE_RECOVERY` a fix off
every corridor road also has to lie nearer the exit than any other road:
the car has already been seen off the plan, as often on the road past the
exit as on the exit, and a receiver reporting half its real error scatters
fixes off that road by as much as four times the error it reports. A drive
that took the exit after recovery started still finishes there. The coverage is read from the
corridor itself — the nearest point near the exit where it stops following
a road. That is a road end, or one of the corridor's open ends: an edge
the corridor holds one road on from while the network carries another on
that the corridor does not hold. The release builder records those open
ends, because past Tomigaya C2 leaves the corridor with no road end to show
it. The compiler follows the roads leaving the exit decision until
300 m from the exit, so a car off all of them there has taken it. An exit
ramp can run within metres of the road it leaves for its whole length (C1
Shiodome and C2 Itabashi-honcho do), so neither the matcher's choice of
pass nor its confidence tells them apart before the ramp ends; the evidence
is where the car goes after it. The check runs before post-tunnel
reacquisition holds the fix back, because a ramp beside a covered earlier
pass can leave reacquisition pending. The unplanned-exit handover is
checked after it on the same fix and does not fire while a run of the exit's
evidence is open: the same fixes past the exit are often both, and the exit
needs one more of them than the handover. That run finishes the drive
within two more fixes or breaks, and a break lets the handover fire.
The drive then finishes at the terminal occurrence and enters `EXIT_TRANSITION`. Driving on past the exit
is a deviation and never finishes the journey. The Finish control and its
Siri action remain a fallback gated on an admitted position near the end.

## Route-aware map matching

Nearest-road snapping is unsafe on stacked carriageways, parallel ramps, tunnels,
and repeated route geometry. Use a hidden Markov model with an online Viterbi or
bounded beam decoder.

The executable comparison floor lives under `benchmarks/map-matching/`. Its six
synthetic fixtures contain receive-ordered observations, explicit ground-truth
occurrence intervals, branch decisions, source labels, and expected failures for
a deliberately weak `NearestEdgeNegativeControl`. The shared evaluator detects
false high-confidence edge and branch choices, unresolved high-confidence ties,
stale high-confidence fixes, missing occurrence identity, backward occurrence
jumps, and branch commits made inside an observation gap. The negative control
does not become a fallback matcher merely because its expected failures are
reproducible.

### Apple observation boundary

`CoreLocationObservationAdapter` is the only Apple-framework entry point into
the live matcher. It converts each `CLLocation` callback batch into ordered
`RouteMatcherObservation` values while preserving the fix timestamp, callback
receive timestamp, deterministic observation ID, horizontal accuracy, valid
course/speed evidence, and source provenance. Invalid coordinates, non-positive
horizontal accuracy, unrepresentable or future timestamps, and software-
simulated locations are recorded as typed rejections. Simulation can be admitted
only through an explicit testing policy.

Apple source evidence and CarPlay test context are different fields:

- `CLLocation.sourceInformation.isProducedByAccessory` means an external
  accessory such as CarPlay or MFi produced the location; it does not identify
  wired versus wireless transport.
- `isSimulatedBySoftware` records software simulation and is rejected by the
  production default.
- a connected CarPlay scene is stored as `CONNECTED_TRANSPORT_UNKNOWN` unless a
  passenger-operated field run explicitly declares wired or wireless context;
- `WIRED_CARPLAY` and `WIRELESS_CARPLAY` in matcher fixtures are calibration
  cohorts, not claims about the physical GPS source.

The system source-evidence reader is replaceable for deterministic tests, but
production uses Core Location's values unchanged. Nine focused tests cover
source separation, simulation policy, invalid/future fixes, motion-field
sanitization, callback order, stale no-signal delivery, receive-time reversal,
and the live matcher handoff. A separate entry adapter uses the same preserved
provenance and the product-release admission context; it does not infer wired or
wireless transport and cannot grant navigation progress itself. Its typed output
is accepted only by the actor's ordered entry-evidence gate. These tests do not
replace iPhone/head-unit field tests.

### Private trace and calibration boundary

`CoreLocationMatcherCalibrationSession` executes the actual
`CoreLocationObservationAdapter` → `RouteMatcherSession` path in callback order
and measures both stages with monotonic uptime. It records accepted estimates,
adapter rejections, matcher rejections, source provenance, and timings through
`CoreLocationPrivateTraceRecorder`.

The privacy split is structural rather than a naming convention:

- `MatcherPrivateTrace` is always `PRIVATE_RAW_LOCATION`. It contains coordinates,
  observation IDs, route-plan ID, device/OS, mount, and optional head-unit detail.
  The recorder is memory-only and offers no persistence API.
- `MatcherCalibrationReport` has no coordinate, observation ID, trace ID,
  route-plan ID, device model, mount, or head-unit field. It contains an opaque
  device-configuration ID, scalar counts, nearest-rank p95 timings, and observed
  reliability bins.
- raw inputs remain under ignored private storage. Only a deliberately reviewed,
  coordinate-free report is structurally eligible for tracking.

Evaluation is scoped to exactly one network snapshot, matcher algorithm/config,
device configuration, and field transport context. Combining phone, wired,
wireless, or unknown-transport runs by accident fails. Ground-truth annotations
must name accepted matched observations; attaching truth to a rejected sample is
an error rather than a silently ignored record.

The provisional evaluator requires held-out samples per observed source cohort
and blocks on any annotated false `HIGH` edge or occurrence. Its default 30-
sample floor is only a small-sample guard, not statistical proof or release
approval. Synthetic collection and software-simulated samples have explicit
non-field gate states and cannot satisfy the field floor. Current confidence is
categorical, so Brier score remains unavailable until the matcher emits a
calibrated probability; observed accuracy by confidence bin is descriptive only.

Thirteen focused tests cover raw/report separation, mixed-scope rejection,
held-out sufficiency, false-`HIGH` blocking, synthetic/simulated exclusion,
annotation validity, p95 calculation, Apple provenance mapping, real pipeline
timing, adapter rejection, and matcher receive-order rejection. These tests
prove the recording/evaluation contract, not any iPhone performance result.

The internal iPhone shell now supplies the first real Apple lifecycle adapter
for this evidence boundary. Its foreground-only calibration panel requires
explicit device/mount metadata and transport scope before requesting when-in-use
location. A bundled loader joins the exact tracked K7 ODbL database to its
candidate RoutePlan, verifies 13 occurrence edges plus two divergence
alternatives, and refuses any snapshot, facility, timestamp, direction,
occurrence, or licence drift while requiring `navigation_authority=false`.
Delegate batches feed the existing calibration session unchanged. Raw traces
remain in memory and are destroyed on discard; the UI exposes only counts,
cohort/confidence status, and the coordinate-free report gate. This adapter does
not create a
`NavigationSession`, render position, run in the background, or turn candidate
data into release evidence. No real device trace has run yet.

### Candidate generation

- Query directed edges from an R-tree or equivalent spatial index using the
  reported horizontal accuracy plus a bounded margin.
- Include expected route occurrences and a limited legal deviation neighborhood.
- Keep the same edge entity at different route occurrences as distinct states.
- Record Core Location external-accessory evidence separately from the declared
  phone/wired/wireless field calibration cohort.

### Emission cost

Combine:

- perpendicular distance normalized by horizontal accuracy;
- course/heading agreement when accuracy and speed make it meaningful;
- direction and level/structure compatibility;
- a route-occurrence prior that prefers the active plan but never makes an
  impossible observation appear valid.

### Transition cost

Compare the legal graph path between candidate states with observed elapsed time,
displacement, speed, and feasible movements. Penalize impossible direction changes,
unobserved decision zones, backward occurrence jumps, and implausible travel time.

### Confidence and commit policy

Confidence is derived from candidate separation and calibrated on replay data. It
is not a renamed GPS accuracy value. A branch or phase transition commits only
when the winning path is sufficiently separated from alternatives and the
required movement evidence is present.

Adapters therefore report route-candidate resolution separately from observation
quality. `AMBIGUOUS` keeps the topology marker unresolved and blocks occurrence
progress even if the coordinate itself is fresh and accurate. `RESOLVED` must
name exactly one occurrence after combining the winner and retained candidate
IDs; contradictory resolved evidence fails closed. A later explicit singleton
may clear that ambiguity. This prevents a stacked carriageway or repeated route
entity from being committed merely because one provisional candidate was first.

A pass of the plan whose direction opposes the car's moving course by more
than the off-plan heading tolerance (60°, or the fix's course accuracy when
wider) is not a candidate for that ambiguity. A drive out along a radial
route and back meets its own other carriageway there — stacked over the
road the car is on, as on C2 between Itabashi and Kohoku, or a few metres
beside it — and counting it held progress LOW for minutes. Off-plan roads
keep counting regardless of direction; the evidence covers only the plan's
own passes.

Valhalla Meili implements an HMM/Viterbi matcher and exposes configurable emission
and transition parameters, so it is the first external oracle. Its output still
uses Valhalla edges and must be translated before comparison with Kaido occurrences.

`ValhallaMatcherReplayOracle` now implements that bounded comparison path. It
uses the manifest-bound `osm_changeset` and expands each provider edge through
OSM way ID, begin/end node ID, and digitized direction on the exact Kaido graph.
Unlike strict selected-route translation, the provider-edge translator preserves
repeated traversal. A matched point's along-edge fraction selects one translated
segment only when it is not within the declared boundary tolerance; otherwise
the result stays ambiguous.

Valhalla 3.8.2's JSON serializer emits `end_node` only when at least one node
category attribute is active. The bounded request therefore includes `node.type`
alongside `edge.end_osm_node_id`; omitting that activation field produces no end
node identity even though the edge filter itself is present.

The batch request preserves increasing observation time and disables Meili point
interpolation. Because Meili accepts one trace-level GPS accuracy and search
radius rather than Kaido's per-observation accuracy values, the adapter records
the maximum reported accuracy and derives one disclosed bounded radius. A stale
point received out of timestamp order is rejected rather than reordered, so the
batch oracle cannot claim to model that online case.

Most importantly, `matched` is not treated as `HIGH`. The documented response
contains match type and distance but no calibrated confidence and no RoutePlan
occurrence. The adapter emits `LOW`, leaves occurrence absent, and cannot advance
the journey reducer.

The first private same-snapshot controlled window used five reviewed entrance
chains at exact geometry, 5-meter displacement with 10-meter declared accuracy,
and 10-meter displacement with 20-meter declared accuracy. Across 15 fixtures,
195 observations per repeat, and 45 provider requests, every repeated report was
value-identical and edge top-1 was 192/195. All three LOW-confidence misses were
at the first Tomigaya entrance-mouth observations; later ramp and merge points
recovered. Occurrence remained 0/195 by design. This is protocol and identity
evidence from synthetic graph-derived observations, not device calibration or a
reason to give Meili live navigation authority.

`RouteAwareSwiftMatcher` is now the first executable platform-light alternative.
Its hidden state is `(directed edge, RoutePlan occurrence)`. Geometry distance
and heading form the emission score; forward occurrence order, along-edge
progress, elapsed time, speed, and graph connectivity constrain transitions.
It consumes fixes in receive order, never advances on a stale fix, and caps
ambiguous or first post-gap evidence at LOW. It emits no prediction-only HIGH
commit inside an observation gap.

On the six tracked fixtures the prototype is deterministic with 18/23 edge
top-1, 21/21 occurrence, and no named safety failure. The edge count deliberately
does not reward guessing: three stacked points and one equal parallel-road point
abstain, while the first noisy wrong-branch point remains uncommitted. On the
same private five-entrance window it produced 190/195 edge top-1 and 195/195
occurrence hypotheses. All five non-top-1 results were LOW abstentions with no
selected edge. Meili produced 192/195 edge top-1 and 0/195 occurrence, with two
LOW wrong-edge selections and one ambiguity at Tomigaya.

This selects pure Swift for the live matcher boundary. `RouteMatcherSession` now
turns the algorithm into a fixture-independent incremental API: the session is
bound to one RoutePlan and versioned `RouteMatcherCorridor`, accepts observations
in receive order, retains temporal path state, rejects invalid receive ordering, and
supports explicit reset or restart at a reviewed occurrence. A fixed-grid
spatial index measures only nearby corridor edges before expanding their route
occurrence states. A score beam and configurable active-state cap bound growth
when the same edge appears across many laps. Diagnostics expose indexed/query
edge counts, active states, and accepted observations without making those
values navigation authority.

The replay adapter now uses this same session rather than a separate batch
implementation, and streamed output is value-identical to batch output on
all tracked fixtures. KR-S16 drives the public session through the scenario
adapter and `NavigationEngine`: stale evidence does not mutate the session, the
first post-gap occurrence hypothesis remains LOW, a fresh second observation
may commit HIGH, and restarting the matcher cannot move navigation backward.

For HIGH unambiguous Swift results, `MatcherEstimate.fractionAlongEdge` carries
the selected geometry projection separately from `distanceMeters`, which is the
lateral point-to-road residual. `GuidanceProgressBridge` accumulates the
remaining current edge, complete intervening route occurrences, and the reviewed
offset to the target movement's DecisionZone. Every binding is occurrence-scoped,
so a repeated edge on another lap is not interchangeable. LOW results, external
oracle estimates without along-edge progress, skipped occurrences, incomplete
geometry, and ID drift fail closed. KR-S18 proves this deterministic boundary;
it is not a substitute for field-calibrated geometry or prompt timing.

This is still not a calibrated production engine. The trace and reliability
pipeline now exists, but the current grid has only synthetic complexity coverage
and zero iPhone/head-unit calibration traces. No on-device CPU, memory, thermal,
or battery profile exists. Actual device evidence is the next core gate. C++ or
Rust is not justified unless profiling this bounded implementation exposes a
measured failure that cannot be fixed within the Swift boundary.

## Navigation continuity

The geographic vehicle marker uses a fresh, accurate moving course for live
input, independently of the route tangent used by the expressway following
camera. Stationary, uncertain, stale, and degraded input shows a position dot.
Its screen direction compensates for the camera's current heading and pitch,
including user rotation and camera animation. Preview surface heading uses the
current route segment rather than looking a percentage of the entire leg ahead.

Both maps place direction arrows in screen space, starting at the current
ordered occurrence. The geographic map projects the same 1.2 km section
it highlights through the current camera. During live guidance the arrows
and road direction label require a current high-confidence position. They
retire together on a hold, a tunnel estimate or an unresolved junction.
The label uses directed mainline membership. C2 lacks these tags, so an
unambiguous entrance or the last reviewed outgoing movement can supply its
direction only along a continuous run of C2 edges.

Ordinary-road maneuver icons recognize only explicit leading actions in the
provider's supported localized instructions; unrecognized actions use a neutral
marker. Journey phase never supplies a left or right turn. Reviewed expressway
icons use the exact movement's branch side. The critical instruction wraps at a
readable size rather than shrinking or truncating the destination road name.

Navigation continuity takes priority over feature expansion. A started journey
must retain its route through recoverable positioning, network, and audio
interruptions. Recovery is automatic when trustworthy input returns; a retry
button is not the acceptance criterion for a transient failure.

Primary-source comparison checked on 2026-09-07:

- [Google Maps GPS guidance](https://support.google.com/maps/answer/12244322?hl=en)
  distinguishes an unreliable navigation fix from merely displaying a location.
  Kaido must expose loss of confidence and resume after a consistent window,
  including windows that cross short consecutive route occurrences.
- [Google Maps offline navigation](https://support.google.com/maps/answer/6291838?co=GENIE.Platform%3DiOS&hl=en)
  keeps driving guidance available within a downloaded area without live traffic
  or alternate routes. Kaido's bundled Shuto route must similarly survive loss
  of connectivity. Provider basemap availability and online ordinary-road
  recalculation remain separate limitations, not reasons to end that route.
- [Mapbox automatic rerouting](https://docs.mapbox.com/ios/navigation/guides/turn-by-turn-navigation/rerouting/)
  starts from the current location after detecting a deviation. Kaido's ordinary
  road legs automatically recalculate after consistent accurate off-route fixes;
  failed requests retain the route and remain eligible after the cooldown.
  Expressway recovery continues to obey the selected route's legal later-rejoin
  contract. Weak GPS alone must not authorize a different road.
- [Apple audio interruption handling](https://developer.apple.com/documentation/avfaudio/handling-audio-interruptions)
  requires audio lifecycle recovery. Kaido must admit fresh guidance after an
  interruption without replaying obsolete instructions or stopping positioning.

Acceptance exercises loss and return of input through the live App path, not
only a changed status label. Deterministic evidence does not establish Bluetooth
acoustic reliability or Yamate Tunnel field accuracy.

## Tunnel behavior

When GPS observations stop:

1. preserve the last reliable candidate set and occurrence progress;
2. propagate only along legal expected movements using elapsed time and the last
   reliable speed as weak evidence;
3. optionally use Core Motion turn/acceleration evidence only when device
   availability and mounting calibration are known;
4. increase uncertainty continuously;
5. do not commit an ambiguous tunnel branch during the gap;
6. on signal return, replay a short buffered window before confirming a new state.

The iPhone builds a display anchor from a fresh HIGH projection on a covered
edge or within 100 m of its portal on the same approach. The bound is the
earliest of the end of continuous cover, the next released junction movement,
and the end of the route. Each HIGH fix replaces the anchor. A plan change,
rest, recovery, or end of the drive withdraws the estimate.

Without supporting samples, the original speed-only estimate expires at
45 seconds. Continuous evidence can drive the display-only odometer for up
to 15 minutes, subject to the route bound and a 180 m uncertainty budget.
An established feed gap over two seconds freezes the odometer until another
anchor. These are experimental limits. No accuracy percentage is implied.

- Core Motion samples at 10 Hz during active expressway navigation. The
  phone screen faces the cabin. Two seconds of stable gravity calibrate the
  forward axis and a small acceleration bias. Tilt or excessive rotation
  disarms the mount. A change of orientation requires recalibration.
  Relative altitude is separately authorized while parked. Its rate only
  reduces the horizontal component of an existing displacement.
- The course uses cumulative edge distance and signed bearings on the
  selected traversal. Six successive heading changes spaced at least 20 m
  apart can correct a distinctive bend within a 40 m search radius. The
  winning alignment must improve on zero offset and beat separated
  alternatives. The correction is applied gradually during forward travel.
- An iOS [accessory-provided location](https://developer.apple.com/documentation/corelocation/cllocationsourceinformation/isproducedbyaccessory)
  may supply speed independently of horizontal position. Speed accuracy
  must be within 2 m/s and observation age at most 1.5 seconds. Car audio
  may trigger the parked Bluetooth permission request. It cannot identify
  the navigation transport, unlock a matcher cohort, or supply velocity.
- Automatic OBD2 is enabled by default and requires Bluetooth permission.
  A saved selection takes priority. Without one, only a uniquely recognized
  OBD adapter among [system-connected devices](https://developer.apple.com/documentation/corebluetooth/cbcentralmanager/retrieveconnectedperipherals(withservices:))
  with service FFF0 is eligible. The adapter must support FFF1 notifications
  and FFF2 writes. Explicit discovery is limited to 12 seconds. The single
  [vehicle speed request](https://www.csselectronics.com/pages/obd2-pid-table-on-board-diagnostics-j1979)
  is ASCII 010D followed by carriage return. One request is outstanding at a
  time. Header-free 41 0D replies report km/h. Reject ambiguous, late,
  malformed, out-of-range and implausible samples. Only explicit selections
  persist after verification. A recent valid OBD2 reading takes priority
  over accessory speed, with mounted motion supplying turn evidence.

Both maps use the same fraction. During estimation the current source,
uncertainty state and planned sign replace exact maneuver distance. At the
limit the banner identifies the hold. Full speech permits a position reminder
every three minutes after at least 30 seconds of quiet. No sensor projection
resolves a branch, issues a turn command, counts a lap, records speed,
finishes a journey or enters the authoritative checkpoint.

The location source remains active through transient `locationUnknown` errors;
the driving status explicitly says it is reacquiring or waiting for positioning.
This retries through Core Location's ongoing updates without restarting the
journey or advancing from a tunnel estimate.
After a terminal source failure, an explicit resume may start the source again
when the same release-bound runtime, foreground state, background capability,
and location permission allow it. A transient outage does not require resume.

The feasibility reducer makes that final step explicit. After a low or lost
tunnel observation, signal reacquisition is `PENDING`. A single good coordinate
does not advance the route or restore a precise topology marker. At least two
high-confidence occurrence-level candidate sets must arrive at distinct,
increasing timestamps within a bounded gap. They must intersect to one exact
current-or-later occurrence, or identify singleton consecutive occurrences
with the new observation explicitly resolved, before the state is `CONFIRMED`.
The latter permits a moving car to cross a short edge between fixes without
resetting recovery; it never bridges skipped occurrences or an ambiguous branch.
A low-confidence observation resets the pending window. While confirmation is
pending, the live session also withholds precise matcher output and speech.
KR-S33 covers moving recovery alongside the repeated-road ambiguity in KR-S03.
Entity IDs are insufficient because the same road may appear in
multiple route occurrences. The initial two-observation and five-second values
are deterministic spike parameters, not field-calibrated release thresholds;
replay and field evidence must calibrate them separately for phone, wired,
wireless, and accessory-produced location sources.

Core Motion can provide attitude, rotation rate, and acceleration, but phone
placement varies and inertial drift accumulates. It is supporting evidence, not a
promise of precise tunnel dead reckoning. Some Core Location fixes may be produced
by a CarPlay accessory; record that source and compare it separately rather than
assuming every head unit supplies better tunnel positioning.

## Guidance architecture

Session construction resolves route occurrence indices once when building the
guidance-target lookup. Every segment still chooses its nearest applicable
decision, including overlapping stages; preparation does not repeatedly scan the
entire RoutePlan for each anchor on each segment.

The driver can select full, concise, or muted speech without pausing navigation.
Concise mode omits advance stages and expressway mainline confirmations while
retaining commit movements and ordinary-road instructions. Volume and installed
voice selection live in settings, whose audition uses the same voice and
volume resolution as navigation. Routine test launches substitute silent output
for this audition as well as navigation speech.

Explicit repeat reads only the current valid instruction already delivered on
this route. The App rejects repeat while positioning is degraded, navigation is
paused, or the instruction is obsolete. Automatic occurrence consumption remains
unchanged; each requested delivery has a separate callback identity so completion
of an older playback cannot cancel the repeat. Exact recorded-audio lookup retains
the original prompt and occurrence identity.

Guidance is derived from released movement semantics and deterministic anchors:

```text
matched occurrence and progress
→ next DecisionZone
→ prompt stage
→ structured GuidanceFrame
→ localized display + reviewed spoken form
→ phone / CarPlay / released offline audio or AVSpeech fallback
```

The executable `GuidanceFrame` is a `KaidoDomain` value containing prompt, anchor,
anchor occurrence, movement occurrence, and DecisionZone identity; prompt stage;
distance; Japanese and localized decision-point names; maneuver; lane
preparation; Japanese sign target; route shields; and localized display and
spoken content. It may also contain one validated `JunctionViewDefinition` for
the same movement occurrence. Position confidence remains part of the paired
`NavigationSnapshot`. Adapters may shorten layout-specific copy but cannot
change the target movement or reconstruct missing guidance semantics.

Prompt scheduling is occurrence-scoped. Each released
`GuidanceAnchorDefinition` binds one `occurrence_id + anchor_id` pair to one
unique prompt ID. The navigation engine emits that pair once, suppresses repeated
location triggers. Distance-based guidance remains eligible on the exact
remaining approach from its released anchor until the target movement; skipping
the anchor edge does not discard the upcoming instruction. The nearest eligible
movement owns the frame, and reaching that movement clears its old frame.
The presentation accepts an original-anchor frame at a later occurrence only
when it is the actor's actual active frame. An equivalent anchor on a later lap remains eligible because
its occurrence ID is different. The ledger belongs to the shared navigation
core. The default App retains the separate actually-started speech ledger and
persists it at the start callback. A fresh resolved update may authorize a
bounded retry of a previously emitted but unstarted current instruction;
restoration alone and historical frames cannot trigger that retry.

The speech adapter retains a second, output-local consumed set using the full
`prompt_id + anchor_id + anchor_occurrence_id` identity. This does not replace
the engine ledger; it prevents duplicate projection delivery or delayed speech
callbacks from replaying an already admitted command. A new command replaces
older in-flight speech, while stale completion callbacks cannot clear the newer
identity. Completion is recorded separately from cancellation, so a canceled
prompt is never labeled spoken. Audio interruptions never queue obsolete
maneuver guidance for catch-up playback.

An optional `GuidanceAudioRelease` is complete and occurrence-scoped rather than
a generic phrase cache. The manifest covers every released anchor and locale,
binds exact spoken content and local WAV hashes to the same product and route
identities, embeds the passed exact-WAV human review, and is hash-pinned by the
bundled release catalog. Exact matches use recorded playback; absent or
unstartable assets fall back to the installed Apple voice. A prompt that already
began recorded playback is never replayed after an interruption or decoder
failure. Multiple such releases may be attached to one product as selectable
voice packs, but each remains independently all-or-nothing. Runtime never mixes
assets across packs.

`ReleasedGuidanceDefinition` binds that identity to a reviewed trigger distance
and immutable frame template. For one anchor occurrence, thresholds advance from
the outer instruction toward the most actionable eligible instruction. If a fix
jumps across several thresholds, the planner emits only the most actionable
prompt; it does not play historical catch-up speech. Once a later stage has been
emitted, distance jitter cannot regress the active frame to an earlier stage.
Stale timestamps, a non-current occurrence, LOW/ambiguous route evidence, and
post-gap reacquisition cannot update the frame or authorize voice. The engine
returns a transient `GuidancePromptEmission`; the frame itself never means
“speak now.”

## Snapshot storage direction

The live-session checkpoint is separate from graph storage and saved routes:

- encode only coordinate-free navigation reducer state in schema 2.0;
- bind every checkpoint to the exact validated product/navigation release,
  journey plan, runtime policy, network snapshot, RoutePlan, and matcher
  corridor;
- atomically replace one active-session file and delete it on the next lifecycle
  save after completion, or after an explicit discard;
- never restore matcher posterior, a measured marker, partial entry continuity,
  CarPlay ownership, active audio, or a one-shot prompt emission; and
- require a fresh multi-observation location window before measured progress
  resumes.

The C2 simulation checkpoint is deliberately separate from this released
live-session checkpoint. Its provider coordinates and playback index restore
only local demonstration continuity, never a measured marker or release-owned
state.

The whole-Shuto replay uses a separate schema-2.0 app checkpoint, one
atomically replaced file under Application Support; a nine-lap circuit's
`RoutePlan` alone is about 1.8 MB, too large for a UserDefaults value. It binds
the candidate network snapshot, the complete replanned `RoutePlan`, directional
entry and exit, selected preference, recommendation/custom/circuit selection
source, circuit identity and lap count when applicable, bounded surface legs,
phase, map mode, and consumed output prompt IDs. Entry-transition and
expressway checkpoints additionally carry the exact
`ShutoRuntimeAssetIdentity`; restoration recompiles the route-local assets from
the bundled graph and requires both the network-artifact and route-runtime hashes
to match before reconstructing replay state. The hash is an integrity check,
not release authority.

A custom or circuit checkpoint restores its selection only after the exact plan
is reconstructed; the source flag cannot substitute for `RoutePlan` equality.
A prior schema or `RoutePlan` drift is rejected before any journey state is
restored. Invalid startup checkpoints are removed silently when storage remains
writable. Save failures during an active journey and removal failures still
publish a checkpoint issue because recovery cannot then be trusted. A rejected
or failed replacement removes the old checkpoint when possible, so stale
progress or a stale spoken-prompt ledger cannot reappear on the next launch.
Runtime-asset drift returns
the reconstructed route to parked Review instead of restoring progress. An
entry-transition checkpoint must retain zero route progress and no runtime
occurrence or fraction. Restoration is paused, discards matcher posterior and
partial entry continuity, and resumes from the first generated entrance
observation. An expressway restore resumes at the saved occurrence but admits
no new progress until another HIGH replay observation. Replay steps do not
write the checkpoint; pausing and App inactive/background do.
App inactive/background cancels replay, stops current speech, and saves
consumed prompt IDs so reconstruction cannot repeat an admitted command. This
is replay termination recovery, not background navigation or released-session
evidence, and it cannot mint live-input authority. A checkpoint marked as live
instead carries the release-bound `NavigationSessionCheckpoint` and restores
as a paused drive (`LIVE_RESUME_REQUIRED`) with no session attached; only an
explicit resume, against a fresh admission for the same `RoutePlan`, rebuilds
`ShutoLiveDriveSession` from it.

For the first small graph:

- keep source fixtures human-reviewable and separate by licence;
- compile a read-only, versioned snapshot for the app;
- use SQLite with an R-tree or an equivalent compact index for geometry lookup and
  metadata, then build small in-memory adjacency arrays for search;
- store saved route plans as occurrence-based records tied to a snapshot ID;
- reject incompatible or partially migrated snapshots before navigation.

The first saved-route implementation follows that direction without adopting a
UI object graph. `FileSavedRouteLibraryStore` atomically replaces one validated
schema-1.0 library under Application Support. Every record contains a complete
`SharedRouteDocument`; storage origin remains separate from its evidence state.
The App's `SavedRouteLibraryModel` uses the pure
`SavedRouteLibraryEditor` to validate current-schema JSON imports, assign
`SHARED_IMPORT` provenance, rename local display metadata, export the exact
shared document, or delete one stable record. It persists each complete result
before publishing it to SwiftUI; failed I/O cannot expose an uncommitted
library. Unsupported schemas are rejected rather than implicitly migrated. A
stored library that fails to load — unsupported schema, one invalid record, or
a read error — stays byte-for-byte in place: the model publishes no records and
refuses every write with the load error code, so a build that can read the file
recovers every saved route.

The retained release-editor path can reopen a record only after
`SavedRouteReleaseMatcher` finds exactly one whole-RoutePlan-equal current
foreground release. Reopening selects that release's parked
`ReleasedRouteEditorAdapter`; it does not replay choices, compile, admit
pre-drive evidence, or start navigation. Missing, corrupt, snapshot-drifted, or
ambiguous release state stays fail-closed.

The default whole-Shuto planner has a separate current-snapshot resolver.
`savedRouteAvailability` first requires the exact bundled snapshot ID, then
reconstructs and validates every ordered occurrence against the current graph,
including repeated edges, reviewed junction-movement occurrences, directional
entry/exit bindings, and circuit laps. Only that exact match
(`SavedRouteLibraryAvailability.currentSnapshot`) is offered as available to
open. `openSavedRoute` is parked-only, preserves the complete
saved `RoutePlan`, resolves fresh bounded surface legs, and enters Review.
Template source is validated separately: a circuit source must
name a bundled circuit and legal lap count whose newly planned complete
`RoutePlan` exactly equals the saved plan; custom and recommendation sources
cannot carry circuit fields. Valid template parameters survive reopen and
re-save instead of silently degrading a circuit to custom. The saved document
carries no release and its evidence is never promoted. Live start goes through
the same admission as any selected route: a whole-`RoutePlan`-equal bundled
foreground release, or a release rebuilt on device from the bundled snapshot
and released movement bindings.

Do not use SwiftData object relationships as the routing graph. The graph needs
explicit adjacency, stable IDs, spatial queries, and deterministic snapshot
loading rather than UI-oriented object persistence.

## Provider comparison

| Candidate | Best role | Strength | Product mismatch | Direction |
|---|---|---|---|---|
| Custom Swift core | strict Shuto route, recovery, occurrence-aware matching | exact semantics, on-device, deterministic | highest implementation and calibration work | **Required** |
| Apple MapKit | surface access/egress and geographic presentation | native Swift integration, route geometry and steps, CarPlay-compatible platform | server route is opaque; stacked-road path identity is unavailable | **Keep as bounded adapter; RETEST for full B1** |
| Valhalla | first shared open-source surface router and HMM matching oracle | MIT, dynamic costing, map matching, portable C++ and offline support; own route shape can be edge-walked into exact OSM identity | route ranking differs from the other engines; integration/data build weight, operations, distribution, broader coverage, and field review remain | **Leading implementation candidate behind the provider boundary; not RoutePlan authority** |
| OSRM | performance and generic match baseline | fast C++ route/match services, MLD/CH, BSD-2-Clause; complete route node annotations can bind to the Kaido graph | node-pair identity fails on parallel pairs; build must add dataset and left-driving context; generic fastest-path semantics | **Bounded surface baseline proven; release inputs and operations pending** |
| GraphHopper | independent configurable surface baseline | Apache 2.0, turn restrictions, custom models, directional edge keys, and OSM way path details | Java/server footprint; no full OSM node path; import/request simplification must stay disabled; navigation driving-side output is not trustworthy | **Manifest/path protocol and bounded adapter proven; release inputs and operations pending** |
| Commercial full-stack SDK | later build-versus-buy reference | mature maps, traffic, guidance, CarPlay in some products | metered cost, service terms, rerouting authority and data control | **Deferred** |

No provider passes by feature count. Each provider is evaluated only for the
bounded role it may own.

## Dependency rules

- Domain modules do not import Apple frameworks.
- Provider responses are translated into Kaido value types at the boundary.
- Live service output is never a deterministic CI fixture unless reduced to a
  dated, reviewable scalar or geometry record with appropriate licence.
- A provider failure cannot mutate or erase the selected Shuto `RoutePlan`.
- Commercial SDK evaluation requires a separate cost, data-use, and licence
  review before code integration.

## Sources checked through 2026-07-30

- [Apple MapKit for SwiftUI](https://developer.apple.com/documentation/mapkit/mapkit-for-swiftui)
- [Apple `MKDirections.Request`](https://developer.apple.com/documentation/mapkit/mkdirections/request)
- [Apple `MKRoute` geometry](https://developer.apple.com/documentation/mapkit/mkroute/polyline)
- [Apple CarPlay navigation integration](https://developer.apple.com/documentation/carplay/integrating-carplay-with-your-navigation-app)
- [Apple `CPManeuver` junction images and maneuver metadata](https://developer.apple.com/documentation/carplay/cpmaneuver)
- [Apple `CPLaneGuidance`](https://developer.apple.com/documentation/carplay/cplaneguidance)
- [Apple background location guidance](https://developer.apple.com/documentation/corelocation/handling-location-updates-in-the-background)
- [Apple SwiftUI `ScenePhase`](https://developer.apple.com/documentation/swiftui/scenephase)
- [Apple `CLLocation` source information](https://developer.apple.com/documentation/corelocation/cllocation/sourceinformation)
- [Apple external-accessory location source](https://developer.apple.com/documentation/corelocation/cllocationsourceinformation/isproducedbyaccessory)
- [Apple software-simulation location source](https://developer.apple.com/documentation/corelocation/cllocationsourceinformation/issimulatedbysoftware)
- [Apple location timestamp](https://developer.apple.com/documentation/corelocation/cllocation/timestamp)
- [Apple horizontal location accuracy](https://developer.apple.com/documentation/corelocation/cllocation/horizontalaccuracy)
- [Apple course accuracy](https://developer.apple.com/documentation/corelocation/cllocation/courseaccuracy)
- [Apple Core Motion](https://developer.apple.com/documentation/coremotion/)
- [Swift Testing](https://developer.apple.com/xcode/swift-testing/)
- [Swift Package Manager](https://docs.swift.org/swiftpm/documentation/packagemanagerdocs/)
- [Valhalla project and licence](https://github.com/valhalla/valhalla)
- [Valhalla official Docker images](https://github.com/valhalla/valhalla/blob/master/docker/README.md)
- [Valhalla Mjolnir tile build guide](https://valhalla.github.io/valhalla/mjolnir/getting_started_guide/)
- [Valhalla dataset and build identification](https://valhalla.github.io/valhalla/concepts/change-identification/)
- [Valhalla route location heading and tolerance](https://valhalla.github.io/valhalla/api/turn-by-turn/api-reference/)
- [Valhalla 3.8.2 node-snap configuration](https://github.com/valhalla/valhalla/blob/3.8.2/scripts/valhalla_build_config)
- [Valhalla Meili map matching](https://valhalla.github.io/valhalla/meili/)
- [Valhalla Meili matching configuration](https://valhalla.github.io/valhalla/meili/configuration/)
- [Valhalla map-matching API](https://valhalla.github.io/valhalla/api/map-matching/api-reference/)
- [Valhalla `trace_attributes` and `edge_walk`](https://valhalla.github.io/valhalla/api/map-matching/api-reference/)
- [OSRM backend and services](https://github.com/Project-OSRM/osrm-backend)
- [OSRM HTTP route, annotation, and `data_version` contract](https://github.com/Project-OSRM/osrm-backend/blob/0844e3af77896d11998ef6db356a553056652c8e/docs/http.md)
- [OSRM car-profile driving-side handler](https://github.com/Project-OSRM/osrm-backend/blob/0844e3af77896d11998ef6db356a553056652c8e/profiles/lib/way_handlers.lua)
- [OSRM location-dependent left-driving test](https://github.com/Project-OSRM/osrm-backend/blob/0844e3af77896d11998ef6db356a553056652c8e/features/car/side_bias.feature)
- [OSRM licence](https://raw.githubusercontent.com/Project-OSRM/osrm-backend/master/LICENSE.TXT)
- [GraphHopper 11.0 release](https://github.com/graphhopper/graphhopper/releases/tag/11.0)
- [GraphHopper 11.0 local HTTP API](https://github.com/graphhopper/graphhopper/blob/69e50f6e2cfaf0a8e69752df9953ee5f1ac276a4/docs/web/api-doc.md)
- [GraphHopper directional `edge_key` detail](https://github.com/graphhopper/graphhopper/blob/69e50f6e2cfaf0a8e69752df9953ee5f1ac276a4/core/src/main/java/com/graphhopper/util/details/EdgeKeyDetails.java)
- [GraphHopper `osm_way_id` encoded value](https://github.com/graphhopper/graphhopper/blob/69e50f6e2cfaf0a8e69752df9953ee5f1ac276a4/core/src/main/java/com/graphhopper/routing/ev/OSMWayID.java)
- [GraphHopper 11.0 navigation driving-side conversion](https://github.com/graphhopper/graphhopper/blob/69e50f6e2cfaf0a8e69752df9953ee5f1ac276a4/navigation/src/main/java/com/graphhopper/navigation/NavigateResponseConverter.java#L417)
- [Osmium output header options](https://docs.osmcode.org/osmium/latest/osmium-output-headers.html)
- [Newson and Krumm, HMM map matching](https://www.microsoft.com/research/publication/hidden-markov-map-matching-noise-sparseness/)
- [Google road-snapped location updates](https://developers.google.com/maps/documentation/navigation/ios-sdk/reference/objc/Protocols/GMSRoadSnappedLocationProviderListener)
- [Google route location simulation](https://developers.google.com/maps/documentation/navigation/ios-sdk/reference/objc/Classes/GMSLocationSimulator)
- [Mapbox navigation pricing reference](https://www.mapbox.com/pricing)

## Drive controls, history, and shared routes

App Intents expose the foreground live model's existing repeat, speech mode,
route join, lap, finish at the planned exit, rest, resume, and end actions. Joining declares "already on
the expressway" only where the in-app control is offered. Unmute returns to the voice mode the driver
had before muting rather than to full guidance. A lap change, exit handoff or
resume that fails mid-drive is reported as one line on the driving screen, not
only in the planning dock. Siri returns the current valid instruction
through its own dialog output. The app does not record microphone input or send
commands to an application server. Foreground scene registration owns the weak
model reference; it does not introduce a second navigation session.

Drive history persists aggregate recorded intervals, observed lap splits, and
the exact planned route locally, one file per drive; a file that cannot be read
or validated hides only its own drive. The history list reads those files off
the main actor. A checkpoint may retain the aggregate record
without retaining the last raw speed sample. Rest interrupts speed integration;
missing samples and skipped planned laps never become recorded driving. The
existing recording setting also controls collection and history persistence.

Shared `.kaidoroute` files use the existing SharedRouteDocument codec. File
opening imports into the library without replacing navigation. Settings, history,
and the library remain accessible during navigation for passenger operation,
without a parking prompt or motion-based lock. Explicit selection validates the
saved route, closes the previous session, and resolves the new journey from the
current origin. Invalid files do not tear down the active session.

## Surface instruction languages

`SurfaceGuidancePresentation` projects a recognized provider maneuver into fixed
wording for the independently selected interface and voice locales. Keep-side
and turn maneuvers remain distinct. Same-language or unknown instructions retain
the full provider text and actual declared language. Original street/sign text
stays visible beside cross-language cues; no translated text can mutate route
geometry, occurrence identity, or the maneuver icon.

Whole-instruction machine translation is not used for navigation. A native
translation probe changed a keep-right instruction into a right turn and changed
a street name. Fixed maneuver wording avoids that semantic change. Explicit
repetition uses the current localized instruction and retains the existing
automatic speech ledger. Street-name speech localization remains outside this
projection.

## Finish-current-lap action

The engine selects the same road in the final released lap, by the same rule as
dropping one lap, and records one skipped occurrence range. Intermediate lap copies are never published as
visited positions. NavigationSession stages this update, restarts its matcher at
the selected occurrence, and commits the engine change together. The App cannot
name a different target occurrence or exit.

The App retains the current edge fraction and computes progress using actual
route-edge lengths, not occurrence count. It clears obsolete guidance and tunnel
projections after the logical lap change, then persists the existing checkpoint
structure. The original RoutePlan, exit tail, destination, and observed lap
records remain unchanged.

### Directional parking-area paths

The whole-network parking review binds an ordered list of exact source edges
from access to return. A circuit PA anchor appends that path explicitly, even
when its access node also has a bypass or the path repeats a segment. Ordinary
routing excludes `PARKING` edges; the interior carries no numbered-route
membership and never becomes a fare shortcut. Shared approach/return roads keep
their original role. A modelled interior alone does not authorize an unsupported
external-expressway entrance or enroll the route for live navigation.

### Parking-area destinations

A RoutePlan has exactly one terminal facility: `exitFacilityID` or
`destinationParkingAreaID`. A PA destination ends with a `PA_VISIT` occurrence
on the reviewed interior, at the path node nearest the PA point. It has no
return ramp, exit handoff, surface-egress leg or entry/exit tariff quote. The
reviewed editor catalog carries an explicit PA destination and the release
binds the complete route, guidance and matcher corridor to it.

The Bayshore Daikoku run, Daikoku Yokohama loop and scenic tour default to
Daikoku PA. The loop completes its requested laps before its final approach to
the PA. PAs are local, identity-bearing destination-search results; they are
never handed to a surface provider as an untyped nearby point. Choosing an
ordinary onward destination from a PA-ended journey first plans a legal exit.

The navigation actor completes only on a resolved high-confidence match inside
the final contiguous visit to the destination PA. Earlier visits cannot finish
remaining road or lap occurrences. Remaining parking-interior geometry is marked
untraversed rather than counted as driven. No exact parking-bay coordinate or
exit handoff is required; later position callbacks cannot resume the journey.
Replay exercises the same arrival path. Existing saved routes and checkpoints
retain their exact destination type; legacy authored PA visits remain readable,
but the product has no separate PA-stop editor.

Kaido has no PA closure feed, so a closed PA and a missed turn look the same:
the car stays on the road past the PA's entry ramp. The session finds that
ramp's divergence from the corridor alone: the plan's last choice of road
before the final PA visit. Off-plan evidence on a road leaving there ends the
drive with `DESTINATION_PARKING_AREA_NOT_ENTERED` instead of entering
unavailable recovery: everything after the divergence is skipped, and the App
ends it the way a car navigator does. It speaks "near your destination,
guidance has ended" once, completes the journey with a NEAR DESTINATION dock,
and records the drive as ended near the destination, not arrived. Because
that ends the drive, it needs evidence above LOW matcher confidence (the ramp
runs beside the road at first), and the car must be able to have reached the
divergence since its last admitted progress; evidence on that road out of
reach, as when a loop passes near it in an earlier lap, stays an ordinary
deviation. A plan that drives the road past the ramp elsewhere, such as a loop
ending in a PA it passed on the way in, keeps the ordinary deviation too. No
release field carries this, so bundled releases are unchanged.

A mid-route PA stop replaces a stretch of the road the route would otherwise
drive. The session derives that road from the corridor: walking back along the
stop's approach to where the plan left another road, the shortest corridor
path (at most 3 km) that rejoins the plan after the PA without entering it.
Two consecutive fixes on it above LOW confidence, before admitted progress has
reached the PA and at a departure the car can have reached, skip the stop:
its occurrences are recorded as skipped, not driven, and the reach bound stops
counting their length, so progress resumes where the road rejoins the plan. A
fix on that road that does not count is not deviation evidence either, so
passing a stop never enters recovery. A stop whose approach is left elsewhere,
such as the Daikoku approach diverted to the Daikoku-futou exit, is not covered:
that road leaves the expressway, and the unplanned-exit handover below takes
it.

An unplanned exit ends the expressway portion. The session watches strict
route and recovery for fixes the matcher puts on no corridor road, at least
100 m from every road of the bundled expressway network, which the App passes
in with the live admission. Two consecutive ones, as for any deviation, move
the actor to `SURFACE_EGRESS` with `UNPLANNED_EXIT`: neither a recovery nor a
completion. A wrong junction branch onto another expressway leaves the
corridor too, but stays within the network, so it stays in recovery until
the car leaves the expressway.
Past the plan's last choice of road, or with progress or the matcher's
placement at most three occurrences short of it (a short exit ramp crossed in a
fix or two), the same fixes may instead be the planned exit taken. Off the expressway the car left the corridor somewhere, so the
session credits the planned exit when the fix is nearer it — the exit side of
the plan, the roads past its end, and the exit facility's other ramps, which
the corridor records — than any other place the car can have left the
expressway: the end of another road the car can be on, or, where the
network carries that road on past the corridor, the exits the corridor
records within 3 km beyond it. The road the exit leaves can carry on beside
or under the street the car drives away on (Route 6 at Mukojima, Route 4 at
Eifuku, C2 at Senju-Shinbashi), so how near that road is does not decide it.
Fixes on that street read as the road beside it and put the session in
recovery before it can tell a taken exit from a missed one; while that
recovery has no rejoin, began past the last choice and the car is within 500 m
of the exit, `NavigationSessionUpdate.isConfirmingPlannedExit` holds and the
App shows the position as confirming the exit rather than interrupted.
Recovery is unchanged. When the confirmation lapses while that recovery
stands, the car has carried on past the exit, and the App says so once.
The check runs before post-tunnel reacquisition holds the rest of the fix
back, because a car that left right after a tunnel never reacquires the plan.
The App then speaks once and either starts a provider-only ordinary-road leg
(highways avoided) from the car to the journey's end, or ends an exit-only or
PA-ended journey there. That leg completes on arrival without the session,
and a relaunch restores it from the session checkpoint's trigger.

### Pre-departure journey ending

The App persists an explicit journey ending alongside the exact route checkpoint:
return to the fixed planning origin, complete at the directional exit handoff,
or continue to a selected destination. A PA destination finishes inside the
expressway network without surface egress. Older checkpoints without this field
retain their existing destination and surface legs. Exit-only journeys require
surface access but no provider egress; the existing exit-handoff completion path
ends them. Ordinary onward destinations require resolved access and egress. Changing the onward
destination invalidates cached surface comparisons and does not alter RoutePlan.
Changing an exit is an explicit route edit; a circuit retains its course and laps.

### Provider-guided drive

A searched place's route list can include MapKit's own door-to-door routes
(`WholeShutoSurfaceRouteResolving.providerRoutes`). Choosing one starts a
`ProviderGuidedDriveModel`, which is deliberately outside the Kaido runtime:
no `RoutePlan`, no `KaidoProductRelease`, no `KaidoLiveJourneyAdmission`, no
`NavigationSession` and no checkpoint. It reads the same
`ForegroundNavigationLocationSource` the released runtime uses directly, with
background updates only while the driver-started drive runs, and speaks
through its own `GuidanceSpeechCoordinator` keyed by a per-drive identity.
Permission loss or a permanent location error stops background updates,
pending reroutes and speech. Reauthorizing waits for a fresh position.
Choosing a saved route ends the provider drive before opening parked review.
Both provider drives and Kaido surface legs discard pending reroutes when
the car rejoins. A provider reroute can replace the route only with one of
the same road kind. Otherwise the screen reports the missing route and
guidance waits for rejoining or the next eligible recalculation.

It shares the surface-leg rules: step progress by step distance
(`WholeShutoSurfaceRoute.stepProgress`), a 30-100 m corridor that accuracy
only widens, two off-route fixes before rerouting, a 15 s reroute cooldown,
and a spoken position notice only for a fix stale 10 s, once a minute. A fix
already 10 s old when delivered is dropped, a stale gap shows a visible weak-
position line until the next fresh fix whatever the speech mode, and arrival
(50 m from the place, or the line's end) widens with accuracy to at most
100 m, because arrival stops tracking for good. A route
through the Shuto is guided by MapKit's steps there too; it never becomes or
alters a Kaido `RoutePlan`, and Kaido makes no junction claim for it. A
provider route that matches a Kaido candidate's whole path
(`WholeShutoExpresswayTimingMatch`) is not offered separately: the Kaido route
is, with the provider's time.
