import KaidoPresentation
import KaidoRouting
import SwiftUI
import UIKit

/// Builds and caches the whole-network overview layout once per snapshot.
@MainActor
enum WholeShutoNetworkOverviewCatalog {
  static let badgeLabels: [String: String] = [
    "C1": "C1", "C2": "C2", "B": "B", "1_UENO": "1", "1_HANEDA": "1",
    "2": "2", "3": "3", "4": "4", "5": "5", "6_MUKOJIMA": "6",
    "6_MISATO": "6", "7": "7", "9": "9", "10": "10", "11": "11",
    "S1": "S1", "S2": "S2", "S5": "S5", "K1": "K1", "K2": "K2",
    "K3": "K3", "K5": "K5", "K6": "K6", "K7_YOKOHAMA_KITA": "K7",
    "K7_YOKOHAMA_HOKUSEI": "K7",
  ]

  private static var cachedSnapshotID: String?
  private static var cachedLayout: NetworkOverviewLayout?

  static func layout(
    for database: ShutoNetworkDatabase
  ) -> NetworkOverviewLayout? {
    if cachedSnapshotID == database.networkSnapshotID,
      let cachedLayout
    {
      return cachedLayout
    }
    let nodesByID = Dictionary(
      uniqueKeysWithValues: database.nodes.map {
        ($0.nodeID, $0.coordinate)
      }
    )
    let ways: [NetworkOverviewLayout.WayInput] = database.ways.compactMap {
      way in
      guard way.kind == "MAINLINE",
        let routeID = way.routeMemberships.first?.routeID
      else { return nil }
      let coordinates = way.nodeIDs.compactMap { nodesByID[$0] }.map {
        RouteTrackMapLayout.GeoPoint(
          latitude: $0.latitude,
          longitude: $0.longitude
        )
      }
      guard coordinates.count > 1 else { return nil }
      return NetworkOverviewLayout.WayInput(
        routeID: routeID,
        coordinates: coordinates
      )
    }
    let facilities = database.directionalFacilities
      .filter { $0.operationalStatus == "AVAILABLE" }
      .map {
        NetworkOverviewLayout.FacilityInput(
          id: $0.facilityID,
          nameJA: $0.nameJA,
          coordinate: RouteTrackMapLayout.GeoPoint(
            latitude: $0.coordinate.latitude,
            longitude: $0.coordinate.longitude
          ),
          entranceDirectionCount: $0.entranceDirections.count,
          exitDirectionCount: $0.exitDirections.count,
          etcOnly: $0.etcOnly
        )
      }
    let junctions: [NetworkOverviewLayout.JunctionInput] =
      database.junctions.compactMap { junction in
        guard let coordinate = junction.coordinate else { return nil }
        return NetworkOverviewLayout.JunctionInput(
          id: junction.junctionID,
          nameJA: junction.nameJA,
          coordinate: RouteTrackMapLayout.GeoPoint(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude
          )
        )
      }
    let parkingAreas = database.parkingAreas.map {
      NetworkOverviewLayout.ParkingAreaInput(
        id: $0.parkingAreaID,
        nameJA: $0.nameJA,
        baseNameJA: $0.baseNameJA,
        routeID: $0.routeID,
        directionJA: $0.directionJA,
        coordinate: RouteTrackMapLayout.GeoPoint(
          latitude: $0.coordinate.latitude,
          longitude: $0.coordinate.longitude
        )
      )
    }
    let layout = NetworkOverviewLayout.make(
      ways: ways,
      facilities: facilities,
      junctions: junctions,
      parkingAreas: parkingAreas,
      badgeLabels: badgeLabels,
      compression: 1
    )
    cachedSnapshotID = database.networkSnapshotID
    cachedLayout = layout
    return layout
  }
}

/// The whole-network browse map: real snapshot geometry under the focus-plus-
/// context projection in the track-map visual language. Drawing happens in
/// screen space so labels, badges, and marks keep a constant on-screen size —
/// label density therefore self-declutters at low zoom and fills in as the
/// driver pinches closer. Pinch anchors at the fingers, double-tap toggles a
/// closer frame, and panning never lets the diagram leave the screen.
struct WholeShutoNetworkOverviewView: View {
  @Environment(\.kaidoInterfaceLocale) private var interfaceLocale

  /// Planning-state marks drawn on top of the diagram: the driver's position
  /// and the derived entrance/exit pairing for the selected circuit. Purely
  /// presentational — the diagram never carries guidance authority.
  struct PlanningOverlay: Equatable {
    struct Mark: Equatable {
      let point: NetworkOverviewLayout.Point
      let nameJA: String
    }

    var course: [NetworkOverviewLayout.Point] = []
    var courseName: String?
    var highlightedRouteIDs: Set<String> = []
    var currentPosition: NetworkOverviewLayout.Point?
    var entranceMark: Mark?
    var exitMark: Mark?
  }

  let layout: NetworkOverviewLayout
  let visibleBottomFraction: Double
  var initialZoom: Double = 1
  var overlay = PlanningOverlay()
  /// Top strip where labels never place, covering floating UI (the portrait
  /// title bar); landscape hosts controls in a side column and needs almost
  /// none.
  var labelTopInset: Double = 96
  var bottomInset: Double = 0
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  @State private var zoom: Double = 1
  @State private var pan: CGSize = .zero
  @State private var zoomAtGestureStart: Double?
  @State private var panAtGestureStart: CGSize?

  private static let detailZoomThreshold = 1.9
  private static let maximumZoom = 32.0
  private static let doubleTapZoom = 2.4

  private typealias Palette = KaidoMapPalette

  var body: some View {
    GeometryReader { geometry in
      let width = geometry.size.width
      let visibleHeight = overlay.course.isEmpty
        ? geometry.size.height * visibleBottomFraction
        : max(labelTopInset + 1, geometry.size.height - bottomInset)
      let fit = min(
        width / NetworkOverviewLayout.designWidth,
        visibleHeight / NetworkOverviewLayout.designHeight
      )
      CourseCanvas(zoom: zoom, pan: pan) { context, scale, translation in
        draw(
          in: &context,
          zoom: scale,
          pan: translation,
          fit: fit,
          width: width,
          visibleHeight: visibleHeight
        )
      }
      .background(Palette.background)
      .contentShape(Rectangle())
      .simultaneousGesture(
        SpatialTapGesture(count: 2)
          .onEnded { value in
            withAnimation(.easeOut(duration: 0.28)) {
              if zoom > 1.01 {
                zoom = 1
                pan = .zero
              } else {
                setZoom(
                  Self.doubleTapZoom,
                  anchoredAt: value.location,
                  from: (zoom, pan),
                  fit: fit,
                  width: width,
                  visibleHeight: visibleHeight
                )
              }
            }
          }
      )
      .gesture(
        SimultaneousGesture(
          MagnifyGesture()
            .onChanged { value in
              let startZoom = zoomAtGestureStart ?? zoom
              let startPan = panAtGestureStart ?? pan
              zoomAtGestureStart = startZoom
              panAtGestureStart = startPan
              setZoom(
                startZoom * value.magnification,
                anchoredAt: value.startLocation,
                from: (startZoom, startPan),
                fit: fit,
                width: width,
                visibleHeight: visibleHeight
              )
            }
            .onEnded { _ in
              zoomAtGestureStart = nil
              panAtGestureStart = nil
            },
          DragGesture()
            .onChanged { value in
              let start = panAtGestureStart ?? pan
              panAtGestureStart = start
              pan = clampedPan(
                CGSize(
                  width: start.width + value.translation.width,
                  height: start.height + value.translation.height
                ),
                fit: fit,
                zoom: zoom,
                width: width,
                visibleHeight: visibleHeight
              )
            }
            .onEnded { _ in panAtGestureStart = nil }
        )
      )
      .onChange(of: courseFrame(width: width, height: visibleHeight, fit: fit), initial: true) { _, frame in
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) {
          zoom = frame.zoom
          pan = frame.pan
        }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityIdentifier("whole-shuto-network-map")
    .accessibilityLabel(
      copy.resolve(
        japanese: "全体路線図",
        simplifiedChinese: "全网线路图",
        english: "Whole-network map"
      )
    )
    .accessibilityValue(
      {
        let count = copy.resolve(
          japanese: "\(layout.facilityMarks.count)施設",
          simplifiedChinese: "\(layout.facilityMarks.count)个设施",
          english: "\(layout.facilityMarks.count) facilities"
        )
        let parking = copy.resolve(
          japanese: "\(layout.parkingAreaMarks.count)PA",
          simplifiedChinese: "\(layout.parkingAreaMarks.count)个PA",
          english: "\(layout.parkingAreaMarks.count) PAs"
        )
        let notable = layout.parkingAreaMarks.filter(\.notable)
          .map(\.shortNameJA)
        let places = layout.placeMarks.map {
          $0.name(for: interfaceLocale)
        }
        let named = (notable + places).joined(separator: " ")
        var value = "\(count) · \(parking) · \(named)"
        if let name = overlay.courseName { value = name + " · " + value }
        let highlighted = overlay.highlightedRouteIDs.sorted()
        if !highlighted.isEmpty {
          value += " · " + highlighted.joined(separator: " ")
        }
        return value
      }()
    )
  }

  private var copy: KaidoInterfaceText {
    KaidoInterfaceText(locale: interfaceLocale)
  }

  // MARK: - Viewport

  private struct CourseFrame: Equatable {
    let zoom: Double
    let pan: CGSize
  }

  /// Fit the actual traversal between the header and the credit. Changing
  /// the driver marker alone must never undo a manual pan.
  private func courseFrame(width: Double, height: Double, fit: Double) -> CourseFrame {
    var bounds = CGRect.null
    for point in overlay.course {
      bounds = bounds.union(CGRect(x: point.x, y: point.y, width: 0, height: 0))
    }
    guard bounds.width > 0, bounds.height > 0, fit > 0 else {
      return CourseFrame(zoom: initialZoom, pan: .zero)
    }
    let scale = min((width - 88) / bounds.width, (height - labelTopInset - 74) / bounds.height)
    let zoom = min(Self.maximumZoom, max(1, scale / fit))
    return CourseFrame(
      zoom: zoom,
      pan: CGSize(
        width: (NetworkOverviewLayout.designWidth / 2 - bounds.midX) * zoom * fit,
        height: (NetworkOverviewLayout.designHeight / 2 - bounds.midY) * zoom * fit + labelTopInset / 2
      )
    )
  }

  private func contentOffset(
    fit: Double,
    zoom: Double,
    pan: CGSize,
    width: Double,
    visibleHeight: Double
  ) -> CGPoint {
    CGPoint(
      x: (width - NetworkOverviewLayout.designWidth * fit * zoom) / 2
        + pan.width,
      y: (visibleHeight - NetworkOverviewLayout.designHeight * fit * zoom)
        / 2 + pan.height
    )
  }

  /// Applies a zoom anchored at a screen point: the diagram point under the
  /// fingers stays under the fingers.
  private func setZoom(
    _ requested: Double,
    anchoredAt anchor: CGPoint,
    from start: (zoom: Double, pan: CGSize),
    fit: Double,
    width: Double,
    visibleHeight: Double
  ) {
    let newZoom = min(Self.maximumZoom, max(1, requested))
    let startOffset = contentOffset(
      fit: fit,
      zoom: start.zoom,
      pan: start.pan,
      width: width,
      visibleHeight: visibleHeight
    )
    let contentX = (anchor.x - startOffset.x) / (fit * start.zoom)
    let contentY = (anchor.y - startOffset.y) / (fit * start.zoom)
    let centerX =
      (width - NetworkOverviewLayout.designWidth * fit * newZoom) / 2
    let centerY =
      (visibleHeight - NetworkOverviewLayout.designHeight * fit * newZoom)
      / 2
    zoom = newZoom
    pan = clampedPan(
      CGSize(
        width: anchor.x - centerX - contentX * fit * newZoom,
        height: anchor.y - centerY - contentY * fit * newZoom
      ),
      fit: fit,
      zoom: newZoom,
      width: width,
      visibleHeight: visibleHeight
    )
  }

  /// Keeps at least a corner of the diagram on screen in both axes.
  private func clampedPan(
    _ pan: CGSize,
    fit: Double,
    zoom: Double,
    width: Double,
    visibleHeight: Double
  ) -> CGSize {
    let contentWidth = NetworkOverviewLayout.designWidth * fit * zoom
    let contentHeight = NetworkOverviewLayout.designHeight * fit * zoom
    let baseX = (width - contentWidth) / 2
    let baseY = (visibleHeight - contentHeight) / 2
    let margin = 130.0
    var clamped = pan
    clamped.width = min(
      max(clamped.width, -(baseX + contentWidth) + margin),
      width - baseX - margin
    )
    clamped.height = min(
      max(clamped.height, -(baseY + contentHeight) + margin),
      visibleHeight - baseY - margin
    )
    return clamped
  }

  // MARK: - Drawing

  // Interpolate the camera, keeping labels and route widths in screen points.
  private struct CourseCanvas: View, Animatable {
    nonisolated var zoom: Double
    nonisolated var pan: CGSize
    let render: (inout GraphicsContext, Double, CGSize) -> Void

    nonisolated var animatableData: AnimatablePair<Double, CGSize.AnimatableData> {
      get { AnimatablePair(zoom, pan.animatableData) }
      set {
        zoom = newValue.first
        pan.animatableData = newValue.second
      }
    }

    var body: some View {
      Canvas { context, _ in render(&context, zoom, pan) }
    }
  }

  private func draw(
    in context: inout GraphicsContext,
    zoom: Double,
    pan: CGSize,
    fit: Double,
    width: Double,
    visibleHeight: Double
  ) {
    let scale = fit * zoom
    let offset = contentOffset(
      fit: fit,
      zoom: zoom,
      pan: pan,
      width: width,
      visibleHeight: visibleHeight
    )
    func point(_ p: NetworkOverviewLayout.Point) -> CGPoint {
      CGPoint(x: offset.x + p.x * scale, y: offset.y + p.y * scale)
    }
    func path(_ points: [NetworkOverviewLayout.Point]) -> Path {
      var path = Path()
      guard let first = points.first else { return path }
      path.move(to: point(first))
      for p in points.dropFirst() {
        path.addLine(to: point(p))
      }
      return path
    }

    // Stylized Tokyo Bay beneath the network, projected through the same
    // fisheye so the Bayshore Route hugs its coast. Presentation only.
    var water = path(Self.bayOutline(projection: layout.projection))
    water.closeSubpath()
    context.fill(water, with: .color(Palette.water))

    let highlighted = overlay.highlightedRouteIDs
    func junctionIsOnSelection(_ mark: NetworkOverviewLayout.JunctionMark)
      -> Bool
    {
      !highlighted.isEmpty && !mark.routeIDs.isDisjoint(with: highlighted)
    }

    let focused = !overlay.course.isEmpty
    let coursePoints = overlay.course.map(point)
    let weightScale = min(1.4, 0.85 + 0.15 * zoom)
    for polyline in layout.polylines {
      context.stroke(
        path(polyline.points),
        with: .color(Palette.restCore),
        style: StrokeStyle(lineWidth: 2.2 * weightScale, lineCap: .round, lineJoin: .round)
      )
    }

    // A route ID can cover both carriageways or a long continuation past
    // the exit. Only the ordered coordinates of the preview get the ink.
    if focused {
      let line = path(overlay.course)
      context.stroke(line, with: .color(Palette.background),
        style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
      context.stroke(line, with: .color(Palette.baseRoute),
        style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
      var distance = 42.0
      var last = coursePoints[0]
      for next in coursePoints.dropFirst() {
        let dx = next.x - last.x, dy = next.y - last.y
        distance += hypot(dx, dy)
        if distance >= 108 {
          var arrow = Path()
          arrow.move(to: CGPoint(x: -2.5, y: -3.2))
          arrow.addLine(to: CGPoint(x: 1.8, y: 0))
          arrow.addLine(to: CGPoint(x: -2.5, y: 3.2))
          context.drawLayer { layer in
            layer.translateBy(x: next.x, y: next.y)
            layer.rotate(by: .radians(atan2(dy, dx)))
            layer.stroke(arrow, with: .color(Palette.background),
              style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
          }
          distance = 0
        }
        last = next
      }
    }

    var occupied: [CGRect] = []
    func claim(_ rect: CGRect) -> Bool {
      // Labels never place under floating UI at the top of the canvas.
      guard rect.minX >= 4, rect.maxX <= width - 4,
        rect.minY > labelTopInset, rect.maxY < visibleHeight + 20
      else { return false }
      let clearance = rect.insetBy(dx: -4, dy: -4)
      guard !coursePoints.contains(where: { clearance.contains($0) }),
        !occupied.contains(where: { $0.intersects(rect) }) else {
        return false
      }
      occupied.append(rect)
      return true
    }

    // Planning marks claim their space ahead of junction names: the derived
    // pairing and the driver's position always win the label fight.
    for mark in [overlay.entranceMark, overlay.exitMark].compactMap({ $0 }) {
      let center = point(mark.point)
      let labelWidth = Double(mark.nameJA.count) * 13 + 12
      occupied.append(CGRect(x: center.x - labelWidth / 2, y: center.y - 36, width: labelWidth, height: 72))
    }
    if let position = overlay.currentPosition {
      let center = point(position)
      occupied.append(
        CGRect(x: center.x - 16, y: center.y - 16, width: 32, height: 32)
      )
    }

    func onSelection(_ routeIDs: Set<String>) -> Bool {
      highlighted.isEmpty || !routeIDs.isDisjoint(with: highlighted)
    }

    func plateName(
      _ name: String,
      at center: CGPoint,
      color: Color,
      emphasized: Bool,
      offset: CGSize = CGSize(width: 8, height: -26),
      context: inout GraphicsContext
    ) {
      let rect = CGRect(
        x: center.x + offset.width,
        y: center.y + offset.height,
        width: Double(name.count) * 11 + 16,
        height: 20
      )
      guard claim(rect) else { return }
      var leader = Path()
      leader.move(to: CGPoint(x: center.x, y: center.y))
      leader.addLine(to: CGPoint(x: rect.minX + 4, y: rect.maxY - 2))
      context.stroke(
        leader,
        with: .color(Palette.leader),
        style: StrokeStyle(lineWidth: 1.2)
      )
      context.fill(
        Path(roundedRect: rect, cornerRadius: 6),
        with: .color(Palette.plate.opacity(emphasized ? 0.85 : 0.62))
      )
      context.draw(
        Text(name)
          .font(.system(size: 11, weight: .bold))
          .foregroundColor(emphasized ? color : Palette.label),
        at: CGPoint(x: rect.minX + 8, y: rect.midY),
        anchor: .leading
      )
    }

    let detail = zoom >= Self.detailZoomThreshold && !focused
    for mark in layout.placeMarks where onSelection(mark.routeIDs) {
      let pin = point(NetworkOverviewLayout.Point(x: mark.x, y: mark.y))
      let offsets: [Double] = focused ? [-28, 30, 0] : [0]
      guard let offset = offsets.first(where: {
        claim(CGRect(x: pin.x - 15, y: pin.y + $0 - 21, width: 30, height: 42))
      }) else { continue }
      let center = CGPoint(x: pin.x, y: pin.y + offset)
      if focused {
        context.drawLayer { layer in
          layer.translateBy(x: center.x, y: center.y)
          layer.scaleBy(x: 1.25, y: 1.25)
          NetworkOverviewPlaceGlyph.draw(mark.icon, at: .zero, color: Palette.place,
            plate: nil, context: &layer)
        }
      } else if !NetworkOverviewPlacePhoto.draw(
        placeID: mark.id, at: center, emphasized: true, ring: Palette.place, context: &context
      ) {
        NetworkOverviewPlaceGlyph.draw(mark.icon, at: center, color: Palette.place,
          plate: Palette.plate, context: &context)
      }
      if detail || focused {
        let name = mark.name(for: interfaceLocale)
        plateName(name, at: center, color: Palette.junctionLabel, emphasized: true,
          offset: CGSize(width: -Double(name.count) * 5.5 - 8, height: offset > 0 ? 21 : -42), context: &context)
      }
    }

    let showEveryParkingArea = detail
    let parkingAreasToLabel =
      showEveryParkingArea
      ? layout.parkingAreaMarks
      : layout.parkingAreaMarks.filter(\.notable)
    for mark in parkingAreasToLabel {
      let center = point(NetworkOverviewLayout.Point(x: mark.x, y: mark.y))
      let emphasized = onSelection(mark.routeIDs)
      if focused && !emphasized { continue }
      let square = Path(
        roundedRect: CGRect(
          x: center.x - 3.2, y: center.y - 3.2, width: 6.4, height: 6.4
        ),
        cornerRadius: 1.4
      )
      context.fill(square, with: .color(Palette.plate))
      context.stroke(
        square,
        with: .color(emphasized ? Palette.pa : Palette.label),
        style: StrokeStyle(lineWidth: 1.3)
      )
      let name: String
      if showEveryParkingArea, let direction = mark.directionJA,
        !direction.isEmpty
      {
        name = "\(mark.shortNameJA)（\(direction)）"
      } else {
        name = mark.shortNameJA
      }
      plateName(
        name,
        at: center,
        color: Palette.pa,
        emphasized: emphasized,
        context: &context
      )
    }

    for mark in layout.junctionMarks {
      let center = point(NetworkOverviewLayout.Point(x: mark.x, y: mark.y))
      if focused {
        guard junctionIsOnSelection(mark),
          coursePoints.contains(where: { hypot($0.x - center.x, $0.y - center.y) < 10 })
        else { continue }
      }
      let symbol = focused
        ? Path(ellipseIn: CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8))
        : Path(CGRect(x: -2.7, y: -2.7, width: 5.4, height: 5.4))
          .applying(CGAffineTransform(translationX: center.x, y: center.y).rotated(by: .pi / 4))
      context.fill(symbol, with: .color(Palette.plate))
      context.stroke(symbol, with: .color(focused ? Palette.baseRoute : Palette.junctionLabel),
        lineWidth: focused ? 2.2 : 1.4)
      let name = mark.nameJA.replacingOccurrences(of: "JCT・", with: "・")
      let text = context.resolve(Text(name).font(.system(size: 12, weight: .semibold))
        .foregroundColor(Palette.junctionLabel))
      let labelWidth = text.measure(in: CGSize(width: width, height: 22)).width + 12
      let offsets = center.x < width / 2 ? [-labelWidth - 10, 10] : [10, -labelWidth - 10]
      let candidates = offsets.flatMap { x in
        [-10.0, -28.0, 8.0].map { y in
          CGRect(x: center.x + x, y: center.y + y, width: labelWidth, height: 20)
        }
      }
      guard let rect = candidates.first(where: claim) else { continue }
      var leader = Path()
      leader.move(to: center)
      leader.addLine(to: CGPoint(x: rect.midX < center.x ? rect.maxX : rect.minX, y: rect.midY))
      context.stroke(leader, with: .color(Palette.leader), lineWidth: 1)
      context.fill(Path(roundedRect: rect, cornerRadius: 6), with: .color(Palette.plate.opacity(0.85)))
      context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
    }

    if detail {
      drawFacilityDetail(
        in: &context,
        point: point,
        claim: claim
      )
    }

    drawPlanningOverlay(in: &context, width: width, point: point)
  }

  private func drawFacilityDetail(
    in context: inout GraphicsContext,
    point: (NetworkOverviewLayout.Point) -> CGPoint,
    claim: (CGRect) -> Bool
  ) {
    for mark in layout.facilityMarks {
      let center = point(NetworkOverviewLayout.Point(x: mark.x, y: mark.y))
      let dot = Path(
        ellipseIn: CGRect(
          x: center.x - 2.4, y: center.y - 2.4, width: 4.8, height: 4.8
        )
      )
      context.fill(dot, with: .color(Palette.background))
      context.stroke(
        dot,
        with: .color(Palette.label),
        style: StrokeStyle(lineWidth: 1.2)
      )
      let name = mark.nameJA
      let textWidth = Double(name.count) * 9.5 + (mark.etcOnly ? 22 : 0)
      let rect = CGRect(
        x: center.x + 5,
        y: center.y - 6,
        width: textWidth + 24,
        height: 12
      )
      guard claim(rect) else { continue }
      var label = Text(name)
        .font(.system(size: 9, weight: .semibold))
        .foregroundColor(Palette.label)
      if mark.etcOnly {
        label =
          label
          + Text(" ETC")
          .font(.system(size: 7, weight: .heavy))
          .foregroundColor(Color(red: 0.55, green: 0.45, blue: 0.75))
      }
      context.draw(
        label,
        at: CGPoint(x: center.x + 7, y: center.y),
        anchor: .leading
      )
      // Direction glyph: left triangle entrance, right triangle exit;
      // solid = both directions, faded = one (half facility).
      let glyphX = center.x + 7 + textWidth + 4
      if mark.entrance != .none {
        var triangle = Path()
        triangle.move(to: CGPoint(x: glyphX, y: center.y + 2.8))
        triangle.addLine(to: CGPoint(x: glyphX, y: center.y - 2.8))
        triangle.addLine(to: CGPoint(x: glyphX + 5, y: center.y))
        triangle.closeSubpath()
        context.fill(
          triangle,
          with: .color(
            mark.entrance == .full
              ? Palette.entranceFull : Palette.entranceHalf
          )
        )
      }
      if mark.exit != .none {
        var triangle = Path()
        triangle.move(to: CGPoint(x: glyphX + 12, y: center.y + 2.8))
        triangle.addLine(to: CGPoint(x: glyphX + 12, y: center.y - 2.8))
        triangle.addLine(to: CGPoint(x: glyphX + 7, y: center.y))
        triangle.closeSubpath()
        context.fill(
          triangle,
          with: .color(
            mark.exit == .full ? Palette.exitFull : Palette.exitHalf
          )
        )
      }
    }
  }

  private func drawPlanningOverlay(
    in context: inout GraphicsContext,
    width: Double,
    point: (NetworkOverviewLayout.Point) -> CGPoint
  ) {
    func drawMark(
      _ mark: PlanningOverlay.Mark,
      glyph: String,
      color: Color
    ) {
      let center = point(mark.point)
      let disc = Path(
        ellipseIn: CGRect(
          x: center.x - 9, y: center.y - 9, width: 18, height: 18
        )
      )
      context.fill(disc, with: .color(color))
      context.stroke(
        disc,
        with: .color(Palette.background),
        style: StrokeStyle(lineWidth: 2)
      )
      context.draw(
        Text(glyph)
          .font(.system(size: 10, weight: .heavy))
          .foregroundColor(Palette.background),
        at: center,
        anchor: .center
      )
      let labelWidth = Double(mark.nameJA.count) * 13 + 12
      let labelFrame = CGRect(
        x: min(max(center.x - labelWidth / 2, 4), width - labelWidth - 4),
        y: center.y + (glyph == "入" ? -35 : 16),
        width: labelWidth,
        height: 18
      )
      context.fill(
        Path(roundedRect: labelFrame, cornerRadius: 5),
        with: .color(Palette.plate.opacity(0.85))
      )
      context.draw(
        Text(mark.nameJA)
          .font(.system(size: 12, weight: .bold))
          .foregroundColor(Palette.junctionLabel),
        at: CGPoint(x: labelFrame.minX + 6, y: labelFrame.midY),
        anchor: .leading
      )
    }

    if let entrance = overlay.entranceMark {
      drawMark(entrance, glyph: "入", color: KaidoInk.accentCool)
    }
    if let exit = overlay.exitMark {
      drawMark(exit, glyph: "出", color: KaidoInk.accentClay)
    }
    if let position = overlay.currentPosition {
      let center = point(position)
      context.fill(
        Path(
          ellipseIn: CGRect(
            x: center.x - 14, y: center.y - 14, width: 28, height: 28
          )
        ),
        with: .color(KaidoInk.accentCool.opacity(0.18))
      )
      let core = Path(
        ellipseIn: CGRect(
          x: center.x - 6, y: center.y - 6, width: 12, height: 12
        )
      )
      context.fill(core, with: .color(KaidoInk.accentCool))
      context.stroke(
        core,
        with: .color(.white),
        style: StrokeStyle(lineWidth: 2.4)
      )
    }
  }

  /// Coarse Tokyo Bay coastline, land side from Isogo up around the bay to
  /// Ichikawa, closed through open water. Deliberately stylized context —
  /// never a road, toll, or navigation claim.
  private static let bayCoast: [(Double, Double)] = [
    (35.395, 139.615),
    (35.415, 139.640),
    (35.440, 139.665),
    (35.455, 139.685),
    (35.475, 139.710),
    (35.495, 139.745),
    (35.520, 139.775),
    (35.545, 139.795),
    (35.565, 139.785),
    (35.585, 139.770),
    (35.605, 139.775),
    (35.625, 139.780),
    (35.635, 139.795),
    (35.645, 139.815),
    (35.640, 139.835),
    (35.640, 139.860),
    (35.650, 139.895),
    (35.660, 139.930),
    (35.590, 139.925),
    (35.490, 139.845),
    (35.410, 139.730),
    (35.375, 139.650),
  ]

  private static func bayOutline(
    projection: NetworkOverviewLayout.Projection
  ) -> [NetworkOverviewLayout.Point] {
    var points = bayCoast.map {
      projection.project(
        RouteTrackMapLayout.GeoPoint(latitude: $0.0, longitude: $0.1)
      )
    }
    // Two rounds of corner cutting on the closed outline so the shore
    // reads as coastline instead of a polygon.
    for _ in 0..<2 {
      var smooth: [NetworkOverviewLayout.Point] = []
      smooth.reserveCapacity(points.count * 2)
      for index in points.indices {
        let a = points[index]
        let b = points[(index + 1) % points.count]
        smooth.append(
          NetworkOverviewLayout.Point(
            x: a.x * 0.75 + b.x * 0.25,
            y: a.y * 0.75 + b.y * 0.25
          )
        )
        smooth.append(
          NetworkOverviewLayout.Point(
            x: a.x * 0.25 + b.x * 0.75,
            y: a.y * 0.25 + b.y * 0.75
          )
        )
      }
      points = smooth
    }
    return points
  }
}

/// Bundled Wikimedia Commons photographs, cropped to square pins.
private enum NetworkOverviewPlacePhoto {
  static let pinSize: CGFloat = 22

  static func assetName(forPlaceID id: String) -> String? {
    switch id {
    case "place.tokyo-tower": "place-tokyo-tower"
    case "place.tokyo-skytree": "place-tokyo-skytree"
    case "place.haneda-airport": "place-haneda-airport"
    case "place.minato-mirai": "place-minato-mirai"
    case "place.rainbow-bridge": "place-rainbow-bridge"
    case "place.yokohama-bay-bridge": "place-yokohama-bay-bridge"
    case "place.tsurumi-tsubasa-bridge": "place-tsurumi-tsubasa-bridge"
    case "place.katsushika-harp-bridge": "place-katsushika-harp-bridge"
    case "place.goshikizakura-bridge": "place-goshikizakura-bridge"
    default: nil
    }
  }

  static func draw(
    placeID: String,
    at center: CGPoint,
    emphasized: Bool,
    ring: Color,
    context: inout GraphicsContext
  ) -> Bool {
    guard let name = assetName(forPlaceID: placeID),
      let uiImage = UIImage(named: name)
    else { return false }
    let rect = CGRect(
      x: center.x - pinSize / 2,
      y: center.y - pinSize / 2,
      width: pinSize,
      height: pinSize
    )
    context.drawLayer { layer in
      layer.opacity = emphasized ? 1 : 0.55
      layer.clip(to: Path(ellipseIn: rect))
      let imageSize = uiImage.size
      let scale = max(
        rect.width / max(imageSize.width, 1),
        rect.height / max(imageSize.height, 1)
      )
      let width = imageSize.width * scale
      let height = imageSize.height * scale
      layer.draw(
        Image(uiImage: uiImage),
        in: CGRect(
          x: rect.midX - width / 2,
          y: rect.midY - height / 2,
          width: width,
          height: height
        )
      )
    }
    context.stroke(
      Path(ellipseIn: rect),
      with: .color(ring),
      style: StrokeStyle(lineWidth: 1.2)
    )
    return true
  }
}

/// Canonical map pictograms, not filled blobs: Tokyo Tower keeps two decks
/// and open lattice legs; Skytree stays a needle with two rings; bridges
/// keep towers and a deck so they do not read as a tent or a mountain.
private enum NetworkOverviewPlaceGlyph {
  static func draw(
    _ icon: NetworkOverviewLayout.PlaceIcon,
    at center: CGPoint,
    color: Color,
    plate: Color?,
    context: inout GraphicsContext
  ) {
    let box = CGRect(
      x: center.x - 12,
      y: center.y - 16,
      width: 24,
      height: 32
    )
    if let plate {
      let plateRect = box.insetBy(dx: -3, dy: -2)
      context.fill(
        Path(roundedRect: plateRect, cornerRadius: 8),
        with: .color(plate)
      )
      context.stroke(
        Path(roundedRect: plateRect, cornerRadius: 8),
        with: .color(color.opacity(0.4)),
        style: StrokeStyle(lineWidth: 1)
      )
    }

    func p(_ x: Double, _ y: Double) -> CGPoint {
      CGPoint(
        x: box.minX + x / 24 * box.width,
        y: box.minY + y / 32 * box.height
      )
    }
    func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect {
      let origin = p(x, y)
      let extent = p(x + w, y + h)
      return CGRect(
        x: origin.x,
        y: origin.y,
        width: extent.x - origin.x,
        height: extent.y - origin.y
      )
    }
    func stroke(
      _ path: Path,
      width: CGFloat = 1.35,
      cap: CGLineCap = .round
    ) {
      context.stroke(
        path,
        with: .color(color),
        style: StrokeStyle(lineWidth: width, lineCap: cap, lineJoin: .round)
      )
    }
    func fill(_ path: Path) {
      context.fill(path, with: .color(color))
    }

    switch icon {
    case .tokyoTower:
      var antenna = Path()
      antenna.move(to: p(12, 0.4))
      antenna.addLine(to: p(12, 4.6))
      stroke(antenna, width: 1.3)
      fill(Path(roundedRect: rect(8.2, 4.4, 7.6, 2.4), cornerRadius: 0.6))
      fill(Path(roundedRect: rect(5.0, 13.0, 14.0, 2.8), cornerRadius: 0.6))
      var legs = Path()
      legs.move(to: p(9.6, 6.8))
      legs.addLine(to: p(3.2, 31.2))
      legs.move(to: p(14.4, 6.8))
      legs.addLine(to: p(20.8, 31.2))
      legs.move(to: p(10.6, 6.8))
      legs.addLine(to: p(7.4, 31.2))
      legs.move(to: p(13.4, 6.8))
      legs.addLine(to: p(16.6, 31.2))
      stroke(legs, width: 1.35)
      var brace = Path()
      brace.move(to: p(6.4, 15.8))
      brace.addLine(to: p(17.6, 24.4))
      brace.move(to: p(17.6, 15.8))
      brace.addLine(to: p(6.4, 24.4))
      stroke(brace, width: 1.05)

    case .tokyoSkytree:
      fill(Path(roundedRect: rect(11.1, 0.4, 1.8, 27.2), cornerRadius: 0.8))
      fill(Path(ellipseIn: rect(9.4, 5.2, 5.2, 4.6)))
      fill(Path(ellipseIn: rect(7.6, 13.4, 8.8, 5.6)))
      var base = Path()
      base.move(to: p(10.6, 27.0))
      base.addLine(to: p(6.4, 31.4))
      base.addLine(to: p(17.6, 31.4))
      base.addLine(to: p(13.4, 27.0))
      base.closeSubpath()
      fill(base)

    case .airplane:
      var plane = Path()
      plane.move(to: p(1.6, 16.6))
      plane.addLine(to: p(8.8, 15.6))
      plane.addLine(to: p(12.2, 5.2))
      plane.addLine(to: p(14.4, 5.2))
      plane.addLine(to: p(13.2, 15.4))
      plane.addLine(to: p(18.0, 14.8))
      plane.addLine(to: p(21.4, 10.6))
      plane.addLine(to: p(22.4, 11.4))
      plane.addLine(to: p(19.6, 16.8))
      plane.addLine(to: p(22.2, 19.2))
      plane.addLine(to: p(21.0, 20.2))
      plane.addLine(to: p(17.6, 18.2))
      plane.addLine(to: p(13.0, 18.6))
      plane.addLine(to: p(14.8, 27.4))
      plane.addLine(to: p(12.6, 27.4))
      plane.addLine(to: p(10.8, 18.6))
      plane.addLine(to: p(6.4, 19.2))
      plane.addQuadCurve(to: p(1.6, 16.6), control: p(1.2, 18.4))
      plane.closeSubpath()
      fill(plane)

    case .ferrisWheel:
      let wheel = Path(ellipseIn: rect(3.2, 1.6, 17.6, 17.6))
      stroke(wheel, width: 1.55)
      let hub = p(12, 10.4)
      let radius = p(20.0, 10.4).x - hub.x
      for index in 0..<8 {
        let angle = Double(index) * .pi / 4
        let rim = CGPoint(
          x: hub.x + cos(angle) * radius,
          y: hub.y + sin(angle) * radius
        )
        var spoke = Path()
        spoke.move(to: hub)
        spoke.addLine(to: rim)
        stroke(spoke, width: 0.95)
        let gondola = CGRect(
          x: rim.x - 1.5,
          y: rim.y - 1.5,
          width: 3,
          height: 3
        )
        fill(Path(ellipseIn: gondola))
      }
      var legs = Path()
      legs.move(to: p(9.6, 18.4))
      legs.addLine(to: p(6.0, 31.0))
      legs.move(to: p(14.4, 18.4))
      legs.addLine(to: p(18.0, 31.0))
      stroke(legs, width: 1.6)

    case .suspensionBridge:
      fill(Path(roundedRect: rect(4.2, 3.2, 2.4, 24.0), cornerRadius: 0.4))
      fill(Path(roundedRect: rect(17.4, 3.2, 2.4, 24.0), cornerRadius: 0.4))
      fill(Path(roundedRect: rect(3.2, 3.2, 4.4, 2.2), cornerRadius: 0.4))
      fill(Path(roundedRect: rect(16.4, 3.2, 4.4, 2.2), cornerRadius: 0.4))
      var deck = Path()
      deck.move(to: p(0.8, 27.4))
      deck.addLine(to: p(23.2, 27.4))
      stroke(deck, width: 1.8)
      var cables = Path()
      cables.move(to: p(5.4, 5.4))
      cables.addQuadCurve(to: p(18.6, 5.4), control: p(12.0, 14.8))
      cables.move(to: p(1.6, 27.4))
      cables.addQuadCurve(to: p(5.4, 5.4), control: p(3.0, 14.0))
      cables.move(to: p(22.4, 27.4))
      cables.addQuadCurve(to: p(18.6, 5.4), control: p(21.0, 14.0))
      stroke(cables, width: 1.2)
      var hangers = Path()
      for x in [8.0, 12.0, 16.0] {
        hangers.move(to: p(x, 12.4))
        hangers.addLine(to: p(x, 27.4))
      }
      stroke(hangers, width: 0.85)

    case .cableStayedBridge:
      fill(Path(roundedRect: rect(6.6, 2.4, 2.2, 25.0), cornerRadius: 0.4))
      fill(Path(roundedRect: rect(15.2, 2.4, 2.2, 25.0), cornerRadius: 0.4))
      var deck = Path()
      deck.move(to: p(0.8, 27.4))
      deck.addLine(to: p(23.2, 27.4))
      stroke(deck, width: 1.8)
      var stays = Path()
      for x in [1.6, 4.4, 10.4] {
        stays.move(to: p(7.7, 3.2))
        stays.addLine(to: p(x, 27.4))
      }
      for x in [13.6, 19.6, 22.4] {
        stays.move(to: p(16.3, 3.2))
        stays.addLine(to: p(x, 27.4))
      }
      stroke(stays, width: 1.0)

    case .harpBridge:
      fill(Path(roundedRect: rect(4.4, 1.6, 2.2, 25.8), cornerRadius: 0.4))
      fill(Path(roundedRect: rect(16.8, 12.4, 2.0, 15.0), cornerRadius: 0.4))
      var deck = Path()
      deck.move(to: p(0.8, 27.6))
      deck.addLine(to: p(23.2, 27.6))
      stroke(deck, width: 1.8)
      var harp = Path()
      for x in [8.4, 12.0, 15.6, 19.6, 22.4] {
        harp.move(to: p(5.5, 2.2))
        harp.addLine(to: p(x, 27.6))
      }
      stroke(harp, width: 1.0)

    case .archBridge:
      var arch = Path()
      arch.move(to: p(2.0, 27.4))
      arch.addQuadCurve(to: p(22.0, 27.4), control: p(12.0, 1.6))
      stroke(arch, width: 1.7)
      var deck = Path()
      deck.move(to: p(0.8, 27.4))
      deck.addLine(to: p(23.2, 27.4))
      stroke(deck, width: 1.7)
      var hangers = Path()
      for x in [6.0, 9.0, 12.0, 15.0, 18.0] {
        let t = (x - 2.0) / 20.0
        let y =
          (1 - t) * (1 - t) * 27.4
          + 2 * (1 - t) * t * 1.6
          + t * t * 27.4
        hangers.move(to: p(x, y + 0.6))
        hangers.addLine(to: p(x, 27.4))
      }
      stroke(hangers, width: 0.9)
    }
  }
}
