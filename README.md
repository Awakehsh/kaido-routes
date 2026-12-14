# Kaido Routes

Kaido Routes is an iPhone navigation app for the Shuto Expressway. Preview
a course or build a custom route, choose laps and an entrance, then review
the junctions and finish point before driving. Destination search is optional.

The app supports Japanese, Simplified Chinese and English, with independent
voice settings and Japanese road signs. See [current capabilities](docs/product/current-capabilities.md)
and [network coverage](docs/product/network-snapshot.md).

Kaido navigation starts in the foreground only when the selected route
matches a release covering every junction decision. A started session can
continue through screen lock and temporary app switching. See the
[accuracy boundary](docs/product/accuracy-boundary.md) for positioning,
road coverage and field limitations.

The project is not affiliated with or endorsed by Metropolitan Expressway
Company Limited.

## Build and run

Requirements: Xcode 26 or newer, XcodeGen, iOS 18 or newer.

```sh
xcodegen generate
xcodebuild \
  -project KaidoRoutesApp.xcodeproj \
  -scheme KaidoRoutesApp \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  build
```

Debug builds accept preview launch arguments that open one surface directly; a
Release build ignores every one of them and opens the product home. They are
listed in [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Verify

```sh
swift test
swift run kaido-scenarios e2e/scenarios
python3 scripts/validate_e2e.py
python3 scripts/verify_facility_candidate_review.py
python3 scripts/audit_shuto_network.py
python3 -m unittest discover -s scripts/tests
swift run kaido-release validate-product \
  --artifact \
  data/product/releases/k7-northwest-up-aoba-to-kohoku-product-release.json
```

The [verification workflow](.github/workflows/verify.yml) selects checks by
changed path. Before a road test or release, run [iOS qualification](.github/workflows/ios-qualification.yml)
after verification passes. Its unsigned archive does not prove device installation.
See the [test strategy](docs/testing/e2e-strategy.md) for coverage.

## Documentation

| Area | Start here |
|---|---|
| Product | [principles](docs/product/principles.md) · [iPhone experience](docs/product/iphone-product-experience.md) · [current capabilities](docs/product/current-capabilities.md) · [accuracy boundary](docs/product/accuracy-boundary.md) |
| Architecture | [domain contract](docs/architecture/domain-contract.md) · [iOS navigation](docs/architecture/ios-navigation-architecture.md) · [journey lifecycle](docs/architecture/journey-lifecycle.md) |
| Testing | [E2E strategy](docs/testing/e2e-strategy.md) · [scenario catalog](docs/testing/scenario-catalog.md) · [device qualification](docs/testing/ios-physical-device-qualification.md) · [navigation stress](docs/testing/navigation-stress.md) |
| Data and releases | [rebuilding the network](docs/contributing/rebuilding-the-network.md) · [route evidence](docs/contributing/route-evidence.md) · [product release authoring](docs/contributing/product-release-authoring.md) · [App release](docs/contributing/release.md) · [licensing](docs/contributing/licensing.md) |
| Working in this repo | [`CONTRIBUTING.md`](CONTRIBUTING.md) · [`AGENTS.md`](AGENTS.md) · [`SECURITY.md`](SECURITY.md) |

## Contributing

This is a maintainer-led project. Issues — wrong road data, behaviour that
contradicts the documented contract, a build failure from a clean checkout —
are the most useful contribution. Please open an issue and wait for a reply
before writing a feature. [`CONTRIBUTING.md`](CONTRIBUTING.md) has the setup,
verification, and pull-request rules.

## Licence and privacy

Project code is Apache-2.0. The complete database under
`data/route-atlas/osm-derived/` is an OpenStreetMap derivative distributed under
ODbL 1.0 with `© OpenStreetMap contributors` attribution. The root licence does
not relicense that database. [`DATA-LICENSES.md`](DATA-LICENSES.md) accompanies
the bundled machine-readable databases — the whole-Shuto snapshot and the route
releases derived from it — with their attribution, source and direct ODbL URI.
The immutable bundled Route Atlas attribution
catalog remains bound to the retained K7 review bytes. The default
`shuto-whole-network-20260804` surface independently validates the decoded
snapshot's OSM attribution and ODbL metadata, then shows a `© OpenStreetMap`
credit in a corner of every map that draws the network, linked to the
OpenStreetMap copyright page; Settings › About this map carries the full
attribution and the ODbL text. It does not rewrite or inherit the K7 review.

Raw coordinates and personal field traces must not be committed. See
[PRIVACY.md](PRIVACY.md), the
[whole-Shuto OSM distribution notes](data/route-atlas/osm-derived/shuto-whole-network-20260804.README.md),
the retained [K7 OSM review notes](data/route-atlas/osm-derived/README.md), and
[the iOS architecture contract](docs/architecture/ios-navigation-architecture.md).

The distributed iPhone app includes the Apache-2.0 project licence and the
whole-Shuto ODbL data notice. Its information sheet exposes both documents,
the public privacy policy and version. Before a
signed archive is uploaded, validate the exact built app (or `.xcarchive`):

```bash
python3 scripts/validate_ios_release_bundle.py /path/to/KaidoRoutes.app
```

The validator rejects Debug identifiers, internal K7/C2/synthetic fixtures,
unreviewed bundle files, privacy-manifest drift, missing or unreviewed
background navigation modes,
missing localizations or licence bytes, non-iPhoneOS/non-ARM64 application
bundles, and app icons with transparent pixels.
