# Current capabilities

What the shipped product does today, and the exact guarantees behind each
capability. Summarized in [`README.md`](../../README.md).

The default app opens on the whole Shuto network, not a sample route or an
internal review workbench.

- The full-network line map shows all 26 current official route entries,
  directional IC facilities, JCTs, and PAs.
- The geographic map shows the selected route on MapKit and keeps the exact
  Kaido-owned Shuto path separate from bounded surface access and egress.
  Beneath the highlighted route it draws every mainline carriageway — both
  directions — as a muted context layer with no guidance authority.
- The home is route-first: a named route-experience catalog leads the
  planning surface — the C1 inner and outer loops, the C2 inner loop closed
  by the Bayshore Route, the Bayshore westbound run that drives into Daikoku PA, the
  Yokohama-side Daikoku loop, and a scenic grand tour past Haneda, Minato
  Mirai, and the Yokohama Bay Bridge. These three Daikoku experiences end
  inside the PA, including completion of the chosen laps on the loop. The driver
  previews a course by paging through the catalog or choosing from All
  routes. Selecting the experience derives the pairing automatically, presents
  editable endpoints and a separate toll estimate, offers a 1–9 lap count on
  loops, plans the experience as one ordered occurrence sequence, and runs it
  as a round trip through the normal review gate. Tariff bands come from dated ACTIVE
  evidence (normal car, ETC): the minimum band is asserted only with a
  distance safety margin, mid-range amounts stay explicit estimates, and
  nothing is shown until a band is computed. Two dated rules are encoded from
  the operator's own pages: the 2026-10-01 revision now in force (32.472
  yen/km, 300–2,130 yen, the 55.0 km cap distance kept), and the earlier rule
  (29.52 yen/km, 300–1,950 yen) payable through 2026-09-30. The App quotes
  the rule payable on the current calendar day in Japan time, which is how
  the revision took over on 2026-10-01 without a release. Because the tariff uses the
  shortest all-Shuto path between entry and exit, lap count never changes
  the band. Same-named ramps bill as one toll point, and so do the
  interchanges the operator bills together: 王子南 and 王子北; 箱崎, 浜町 and
  清洲橋; 大井南 and 中環大井南. An entrance and exit
  sharing one are not plannable as an exact entry/exit route — the
  planner's toll-point path between them collapses to the ramps
  themselves — so the catalog, the editor, destination search, and a
  reopened saved route never form that pair, and a loop leaves at another
  toll point's exit. Destination search remains an optional
  continuation below the catalog.
- The derived pairing takes the reachable direction-valid entrance that
  reaches the course soonest: the straight line from the origin to the ramp
  at city speed (~27 km/h, the surface-access tiers' 8 km in 15–20 min) plus,
  at the 54 km/h expressway reference, the approach the plan drives before
  its first lap or tour pass. A ramp beside the origin therefore loses to the
  course's own ramp a few kilometers away when its approach is a long
  off-course detour, while a short radial approach still wins. For loops the
  exit is the lowest tariff band among the exits reached within 3 km — one
  inner-ward ramp spacing — of the soonest exit after the final lap, ties
  going to the earlier forward exit. An exit back beside the entrance often
  quotes the minimum band, but after the laps it can be most of another lap
  away; the recommendation never buys a lower band with a pass the driver
  did not choose. Tours keep their soonest course exit.
- A loop that returns to its start — the default ending of the C1 and C2
  loops — is paired for the drive home instead. The fare prices only the
  shortest path between entrance and exit, so the cheapest return trip
  enters near the origin and leaves near it again, driving the approach
  back. The three nearest entrances by straight line are considered,
  leaving out any whose approach exceeds twice the straight line to the
  course's nearest own ramp plus 1 km. Each takes the lowest band among the
  exits whose tail after the final lap is at most its approach plus 3 km
  and drives at most 3 km on the course, ties going to the exit nearer the
  origin and then to the shorter tail; without such an exit it keeps the
  rule above. The lowest band of the three is recommended, ties going to
  the nearer entrance and then to the exit nearer the origin, and the
  card's three entrances are these. Any other ending keeps the rule above.
- A loop's final lap ends where the radial its approach came in on
  branches back off, when that branch lies at most 900 m before the
  radial's merge, rather than at the merge itself. The branch sits just
  before the merge at every C1 and C2 radial (357–845 m, inside the
  junction), so a lap closed at the merge would send the drive home round
  the course again; the 1 lap a driver chose stays 1 lap. Every other lap
  closes at the merge.
- Highway preference defaults to prefer highways: nearby connecting-expressway
  entrances can feed both loops and one-way tours without removing their
  ordered course. Avoid when possible keeps the selected Shuto course and its
  own entrances. Either way the legs to and from the expressway are meant to
  be ordinary roads: MapKit is asked to avoid highways and tolls, and a route
  it flags as using either is taken only when it returns nothing else (an
  access leg that ends on the entrance ramp is often flagged for the ramp
  itself).
- A searched place (other than a PA) opens one route list of at most three
  ways there, fastest first: Kaido routes and MapKit's own door-to-door
  routes, which may use expressways including the Shuto. Cards show time,
  distance and roads only; no toll amount, because MapKit gives only whether
  a route has tolls. A MapKit route that drives a Kaido route's exact path
  (within 60 m and 5 % distance) is listed once, as the Kaido route, with
  MapKit's traffic-aware time. A Kaido route then continues into the parked
  review as before. A MapKit route starts a provider-guided drive at once:
  MapKit's own steps on the header and in speech, reroutes from MapKit after
  two off-route fixes and a 15 s cooldown, no junction insets, and arrival
  within 50 m of the place or at the route's end. A reroute keeps the chosen
  road kind. If no matching route is available, guidance waits and shows the
  issue. Returning to the original
  route cancels the pending reroute. Minutes round up in both the list
  and the drive. Without any MapKit route (offline) the place goes straight to the
  Kaido review. A provider-guided drive is not restored after the app is
  closed and is not written to drive history.
- PAs appear in destination search alongside other places. Selecting one
  plans its exact directional access and an arrival point on the reviewed
  parking interior. There is no separate stop-selection screen. A PA-ended
  route has no exit, exit handoff, surface egress or entrance/exit tariff quote.
  Arrival completes automatically from resolved position evidence inside the PA.
  There is no PA closure feed. A car that stays on the road past the
  destination PA's entry ramp, closed or missed, ends the drive the way a car
  navigator does: one line in the guidance voice language ("You're near your
  destination. Guidance has ended."), a NEAR DESTINATION end dock, and a drive
  record marked as ended near the destination rather than arrived. There is no
  reroute back to the PA. A car that passes a mid-route PA stop by staying on
  the road the stop replaced skips the stop silently: the stop is recorded as
  skipped, not visited, and guidance continues where that road rejoins the
  route.
- Leaving the expressway at an exit the plan does not take ends the
  expressway portion instead of leaving the drive in route recovery. The car
  says "You've left the route. Rerouting." once (in the guidance voice
  language) and ordinary-road guidance, avoiding highways, takes it from where
  it is to the journey's own end: the origin for a return, the searched place
  for a destination. An exit-only or PA-ended journey has no point beyond the
  expressway, so it ends there: "You're near your destination. Guidance has
  ended." within 1 km of the planned exit or PA, otherwise "You've left the
  route. Guidance has ended." The ordinary-road leg survives a relaunch and
  completes on arrival like any other.
- Routing ranks compatible entrances and exits for arbitrary origin and
  destination coordinates, then searches the directed whole-network graph.
- Route choice keeps recommendations and exact customization together. Every
  candidate identifies its directional entrance and exit. Editing a selected
  route experience keeps it: the editor offers the experience's direction-valid
  entrances and only the exits it reaches after the chosen entrance, then
  re-plans the same experience and lap count. An experience that ends inside
  a PA has no exit to keep, so choosing an exit there authors an explicit
  entrance/exit route. A custom pairing constrains
  whichever end the driver fixes first: only exits a directed path reaches
  from the entry, only entrances a directed path leads from to the exit,
  and never the other end's own toll point.
  A search still surfaces an IC the other end rules out, marked unreachable;
  choosing it clears the other end rather than drafting a refused pair. When the bounded
  surface provider resolves both ordinary-road legs for every exact candidate,
  the row uses those comparable ETAs for ordering and shows full-journey preview
  time and distance. A partial provider result preserves deterministic Kaido
  order and labels every card as Shuto-only rather than mixing incomparable
  estimates. Custom selection pins one direction-valid entrance, one
  direction-valid exit, and a route style, previews the resulting route thread,
  and applies its own Kaido-owned `RoutePlan` without turning the map into
  another home surface.
- Route choice leads to one parked route pass before the drive starts. It
  combines the bounded surface access and egress legs with the exact selected
  Shuto route, shows full-journey distance and a preview duration: MapKit's
  estimate for the surface legs, and for the Shuto section MapKit's
  traffic-aware time when MapKit's own route between the section's ends is
  that exact expressway path (within 60 m both ways, ±5 % distance, reported
  as expressway); otherwise, and always for loops, a 60 km/h free-flow
  reference — the same reference as the catalog card. The review labels which
  one it shows. It keeps passage and toll information explicitly unconfirmed when no current
  source exists. Missing a required surface leg blocks review and start rather than
  silently skipping that part of the journey.
- Saved-route import preserves the complete shared `RoutePlan` and never
  upgrades its evidence. A record shown as **Available** has been
  reconstructed and revalidated against the exact bundled whole-Shuto snapshot,
  including repeated occurrences and circuit laps; it reopens parked review.
  The file itself carries no release authority: **Start navigation** is
  prepared exactly as for any other selected route, from a bundled release or
  one built on the device.
- Route occurrences remain ordered and distinct. Directed links represent
  candidate entrances, exits, and junction connectivity; official facility
  facts remain distinguishable from OSM topology.
- The bundled whole-Shuto graph remains a candidate asset rather than blanket
  navigation authority. Five foreground releases are prebuilt for startup
  regression, one representative route for every catalog experience except
  the C1 outer loop. Any other exact `RoutePlan`, the C1 outer loop included,
  is rebuilt and content-addressed on device from the same validated snapshot
  before **Start navigation** is enabled, and only when every junction
  decision it makes is one of the 163 released movement bindings. A route
  through the unreviewed 本牧JCT split on the Bayshore westbound builds no
  release and cannot start; malformed, mismatched, or incomplete plans fail
  closed the same way.
- Every compiled whole-Shuto runtime exposes a deterministic asset identity.
  Its network-artifact hash covers the complete decoded network, including
  source, licence, limitation, and bounds metadata; its route-runtime hash
  additionally covers the exact `RoutePlan`, matcher corridor, decision zones,
  guidance, recovery candidates, and route-edge lengths. This is not a
  `KaidoProductRelease`: the hashes detect input drift but do not grant live-input
  authority or upgrade the graph's evidence status. Entry-transition and
  expressway replay checkpoints persist that identity and return to parked
  review instead of restoring runtime progress when either hash drifts.
- Selecting an exact route prepares its compiled assets, release-bound runtime,
  and reviewed JCT prompt projection off the main actor. **Start navigation**
  stays in `PREPARING` until all three match the full `RoutePlan`; start then
  reuses those values and attaches Core Location last. Changing or abandoning
  the route cancels its preparation. Driving UI reads one route-scoped prompt
  cache instead of recompiling the junction catalog during every map refresh.
- Graph search derives candidate wrong-turn rejoin shapes separately for every
  divergent directed edge. Each candidate is bound to the exact RoutePlan
  divergence occurrence and the observed wrong-turn edge, so one branch cannot
  borrow another branch's recovery. Compiler output alone remains unreleased.
  An exact foreground product release may bind one in-domain candidate into
  its runtime policy; all other deviations remain unavailable rather than
  executing an unreviewed movement. While that released recovery is active,
  the App keeps consuming serialized location observations, renders the
  remaining rejoin path, and returns to the unchanged RoutePlan at its bound
  target occurrence. `kaido-release
  inspect-live-coverage` emits the exact route-local missing guidance,
  candidate-recovery, and released-recovery counts without granting authority.
- Deterministic route playback is a Debug-only review tool. It compiles into
  Debug builds alone: the distributed app offers **Start navigation** and no
  second way to drive a route, and no shipped binary carries a playback entry,
  a launch-argument preview host, or an internal fixture screen.
  The playback covers surface access, entry, expressway travel,
  junction prompts, exit, surface egress, and completion. Entry and expressway
  playback follow the selected network geometry with a maximum 30-meter sample
  spacing. Observation timestamps, course, and the visible position all derive
  from the same 54 km/h reference trace before the explicit 20x presentation
  speed is applied. Every observation still runs through the route-aware
  matcher and actor-owned navigation session. Entry requires ordered, unique
  HIGH continuity on the selected directional entrance, and only an exact HIGH
  occurrence match can advance expressway progress.
- A deterministic whole-route accuracy suite retains exact occurrence,
  directed-edge, fraction, and route-distance truth before adding noise. Three
  representative whole-Shuto routes must keep wrong HIGH edge/occurrence
  commits at zero. The clean profile must meet the default accuracy floor; an
  eight-meter radial-drift profile must retain 100% HIGH occurrence precision,
  at least 20% HIGH coverage, and at most 15 meters p95 route-progress error.
- The Core Location adaptation boundary preserves course and speed uncertainty
  for release-enrolled runtimes. Uncertain course expands the heading model
  instead of being trusted like a precise bearing, and speed uncertainty widens
  travel-distance tolerance. Five foreground releases are bundled for
  deterministic startup. Any other exact selected route is content-addressed
  and admitted on device only when every one of its junction decisions is in
  the released guidance inventory; unmatched routes use Core Location only for
  the planning origin.
- Starting a drive opens the geographic driving map with a
  direction-following camera. The map separates traveled and remaining Shuto
  geometry, makes the next reviewed decision and its distance the dominant
  guidance, and keeps full-journey reference time, distance, and route-thread
  progress together in the lower instrument strip. The next reviewed movement
  may be shown before its decision-zone threshold, while junction insets and
  one-shot speech remain actor-triggered. Touch outranks the route: a pan,
  pinch, or rotate releases the following camera immediately rather than
  fighting the next position fix, and following resumes ten seconds after the
  last touch while the drive is active. The driver's own eye altitude is kept
  across that resume and reset only when the journey changes phase. An
  explicit free-browse/follow control remains available, and releasing through
  it is sticky until the driver asks for following back. A parked planning or
  review map keeps whatever frame the driver moved it to.
  Degraded, interrupted, and tunnel-estimated states
  return to north-up instead of inventing a route heading. In a tagged tunnel
  or covered segment, a live drive may move an amber estimated marker for at
  most 45 seconds from the last HIGH route-resolved fix using bounded speed as
  weak evidence. Its uncertainty halo grows continuously and the marker stops
  before the next released junction movement; the estimate cannot advance the
  matcher, NavigationSession, spoken guidance, exit handoff, or completion.
- With a route selected, the second map presentation is the whole-route track
  map: the entire selected route in one readable frame with every on-route
  IC, JCT, and PA always labeled, component routes visually distinct (the
  Bayshore leg of a C2 circuit renders in its own color), travel-direction
  chevrons that ride on the route colour instead of punching through it, and
  an explicit entrance mark. Panning and pinching it carry inertia and yield
  at the bounds instead of stopping dead. While driving, the current
  position renders above every other layer with a travel-direction indicator;
  nearby labels yield to it, and estimated positioning changes its appearance
  instead of hiding it. Without a selected route the whole-network line map
  remains the network presentation.
- During expressway travel the driver can switch between the normal geographic
  map and the whole-route track map. Both distinguish the dashed driven
  portion from the highlighted near section. The track map stays close to
  the vehicle through a junction. Full voice adds route orientation on long
  approaches and status reminders during prolonged tunnel holds. A junction
  inset appears only when an
  exact adjacent-edge movement matches a reviewed, snapshot-bound definition;
  route-label changes and nearest-JCT geometry cannot create one.
- The reviewed whole-network catalog contains 165 exact movement definitions.
  They bind 163 of the 165 movements at the snapshot's 29 divergent JCTs.
  Their Kaido vectors, branch or continuation instructions,
  Japanese sign targets, and route shields are operator-source-traceable. Each
  exact outgoing occurrence compiles into actor-owned screen guidance and
  one-shot speech per stage: advance preparation where the current approach
  has room, followed by the final branch or continuation cue. Lane indices remain explicitly unreleased, and transitions
  without sufficient approach-specific evidence remain silent.
  The remaining 2, the Bayshore westbound split at 本牧JCT where the restored
  start of K3 branches off, have no guidance until their approach-specific
  signs and legal continuations are reviewed.
- Map facility labels for IC, JCT, and PA, route shields, and physical sign
  targets stay in Japanese. The default whole-network journey provides
  persisted Japanese, Simplified Chinese, and English interface controls plus
  an independently persisted guidance-voice language.

Journey review offers return to the fixed start, finish at the selected exit, or
continue to a searched place, including a PA. The three Daikoku recommendations
default to Daikoku PA; other loops default to return and exact entry/exit routes
default to their chosen exit. Exit-only journeys have no onward surface leg. The map corner
shows only the KAIDO wordmark; route details remain in the route controls and review.

The previous C2 and K7 artifacts remain useful deterministic fixtures. They are
not the default product, do not constrain where a journey may start, and are not
special routing modes.
