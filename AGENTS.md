# Working on Kaido Routes

Read the current Git state and [README](README.md). Follow its documentation
map to the relevant contract. For behavior changes, start with the matching
[scenario](e2e/scenarios/) or add one for the new behavior. Keep changes
within the requested outcome. During autonomous product delivery, prioritize
the next user-visible gap over new process or release machinery.

## Product boundaries

- Lead with route choice. Keep destination search optional and copy neutral.
  Preserve direction, lap count, and ordered occurrences, including repeated
  edges. Keep Japanese sign text visible across Japanese, Simplified Chinese,
  and English interfaces. Voice language is independent.
- Follow the [navigation architecture](docs/architecture/ios-navigation-architecture.md)
  and [journey lifecycle](docs/architecture/journey-lifecycle.md). Keep route
  authority in Swift. Providers cannot change a Kaido plan. Preserve release
  identity, legal recovery, explicit uncertainty and safe hands-free driving.
- Keep driven distance, tariff distance, tolls and passage status distinct.
  Missing or stale dynamic data warrants a warning. Fresh matching closures
  and planned conflicts block navigation. Never infer confirmed opening.
- Follow the [accuracy boundary](docs/product/accuracy-boundary.md) and
  [route evidence rules](docs/contributing/route-evidence.md). Planning uses
  snapshot coverage. Navigation requires reviewed movements. Keep C2 and K7
  fixtures for regression only. Do not restart K7 work without an owner request.
- Keep personal traces, raw coordinates and private research out of Git.
  Verify sources and rights before distributing data. Preserve attribution
  and [third-party notices](DATA-LICENSES.md).

## Delivery

Use a short-lived branch in a Git worktree. Follow [CONTRIBUTING](CONTRIBUTING.md)
for checks and PRs. Routine implementation, dependencies, tests, device delivery
and merges are authorized. Pause for missing access, material cost, destructive
ambiguity or product decisions outside the agreed scope.

- Update the relevant contract when behavior changes. Keep CI deterministic.
  Never weaken assertions to pass. Run the scenario validator after schema or
  scenario changes, and Swift tests and the scenario runner after core or
  scenario semantics change. Exercise affected app paths on simulator and
  connected hardware where applicable.
- On the owner's iPhone, update only Release `app.kaidoroutes` in place.
  Never install `app.kaidoroutes.preview` there. Stop if Release signing fails.
  Keep device smoke results separate from passenger-observed field evidence.
  App Store delivery requires verified account, listing, privacy, licence and
  release evidence.
- Open the PR and enable squash auto-merge. Check the verification result at
  the next natural pause. Resolve failures without bypassing the gate.
  Direct pushes to main are limited to single-file documentation revisions
  or an unavailable PR path. Record the reason in the commit body.
