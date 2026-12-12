import KaidoPresentation
import KaidoRouting
import SwiftUI

struct WholeShutoTrackMapSpan: Equatable {
  let routeID: String
  let startFraction: Double
  let endFraction: Double
}

/// The whole-route track map in the midnight identity: the entire selected
/// route in one readable frame, drawn in screen space so marks and labels
/// keep a constant on-screen size. Facility names ride on collision-managed
/// plates beside their route points — the next facility ahead of the driver
/// always claims first and carries its remaining distance — and the driver
/// can pinch, double-tap, and pan exactly like the network diagram.
struct WholeShutoTrackMapView: View {
  @Environment(\.kaidoInterfaceLocale) private var interfaceLocale

  let layout: RouteTrackMapLayout
  let spans: [WholeShutoTrackMapSpan]
  let entryFacilityID: String
  let currentCoordinate: ShutoCoordinate?
  let routeProgressFraction: Double?
  let isPositionEstimated: Bool
  /// Fraction of the view height left visible above the planning/driving
  /// dock; the whole route must fit inside it at base zoom.
  let visibleBottomFraction: Double
  var routeDistanceMeters: Double = 0
  var showsJunction = false
  var showsCurrentProgress = true
  /// Overrides the top strip where plates never place; portrait derives it
  /// from the floating banner, landscape needs almost none.
  var labelTopInsetOverride: Double? = nil

  @Binding var zoom: Double
  @Binding var pan: CGSize
  @State private var zoomAtGestureStart: Double?
  @State private var panAtGestureStart: CGSize?
  /// While driving the frame follows the position at a closer zoom until
  /// the driver takes over with a gesture; recentering hands it back.
  @Binding var userAdjustedViewport: Bool

  private static let minimumZoom = 1.0
  private static let maximumZoom = 5.0
  private static let doubleTapZoom = 2.2
  private static let followZoom = 2.7
  /// How far past a bound a gesture may drag or pinch before it is pulled
  /// back, and the spring that pulls it.
  private static let zoomOvershoot = 0.14
  private static let panOvershootConstant = 0.55
  private static let settleAnimation = Animation.spring(
    response: 0.42,
    dampingFraction: 0.86
  )

  private typealias Palette = KaidoMapPalette

  var body: some View {
    GeometryReader { geometry in
      let width = geometry.size.width
      let visibleHeight = geometry.size.height * visibleBottomFraction
      let fit = min(
        width / RouteTrackMapLayout.designWidth,
        visibleHeight / RouteTrackMapLayout.designHeight
      )
      Canvas { context, _ in
        draw(
          in: &context,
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
            userAdjustedViewport = true
            withAnimation(.easeOut(duration: 0.28)) {
              if zoom > Self.minimumZoom + 0.01 {
                zoom = Self.minimumZoom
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
              userAdjustedViewport = true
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
                visibleHeight: visibleHeight,
                overshoots: true
              )
            }
            .onEnded { value in
              let startZoom = zoomAtGestureStart ?? zoom
              let startPan = panAtGestureStart ?? pan
              zoomAtGestureStart = nil
              panAtGestureStart = nil
              let settled = min(
                Self.maximumZoom, max(Self.minimumZoom, zoom)
              )
              withAnimation(Self.settleAnimation) {
                if settled == zoom {
                  pan = clampedPan(
                    pan,
                    fit: fit,
                    zoom: zoom,
                    width: width,
                    visibleHeight: visibleHeight
                  )
                } else {
                  setZoom(
                    settled,
                    anchoredAt: value.startLocation,
                    from: (startZoom, startPan),
                    fit: fit,
                    width: width,
                    visibleHeight: visibleHeight
                  )
                }
              }
            },
          DragGesture()
            .onChanged { value in
              userAdjustedViewport = true
              let start = panAtGestureStart ?? pan
              panAtGestureStart = start
              pan = rubberBandedPan(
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
            .onEnded { value in
              let start = panAtGestureStart ?? pan
              panAtGestureStart = nil
              // Carry the flick and settle back inside the bounds. Stopping
              // dead at the fingertip is what makes a hand-rolled pan feel
              // unlike a map; so is snapping out of an overscroll.
              withAnimation(Self.settleAnimation) {
                pan = clampedPan(
                  CGSize(
                    width: start.width
                      + value.predictedEndTranslation.width,
                    height: start.height
                      + value.predictedEndTranslation.height
                  ),
                  fit: fit,
                  zoom: zoom,
                  width: width,
                  visibleHeight: visibleHeight
                )
              }
            }
        )
      )
      .overlay(alignment: .bottomTrailing) {
        if currentCoordinate != nil, userAdjustedViewport {
          Button {
            userAdjustedViewport = false
            withAnimation(.easeOut(duration: 0.3)) {
              followPosition(
                fit: fit,
                width: width,
                visibleHeight: visibleHeight
              )
            }
          } label: {
            Image(systemName: "location.fill")
              .font(.system(size: 15, weight: .black))
              .foregroundStyle(Palette.position)
              .frame(width: 44, height: 44)
              .background(Palette.plate.opacity(0.92))
              .clipShape(Circle())
              .overlay {
                Circle()
                  .stroke(Palette.leader, lineWidth: 1)
              }
          }
          .buttonStyle(.plain)
          .padding(.trailing, 14)
          .padding(.bottom, geometry.size.height - visibleHeight + 58)
          .accessibilityIdentifier("whole-shuto-track-map-recenter")
        }
      }
      .onAppear {
        if currentCoordinate != nil {
          followPosition(
            fit: fit,
            width: width,
            visibleHeight: visibleHeight
          )
        }
      }
      .onChange(of: showsJunction) {
        guard !userAdjustedViewport else { return }
        followPosition(fit: fit, width: width, visibleHeight: visibleHeight)
      }
      .onChange(of: geometry.size) {
        guard !userAdjustedViewport else { return }
        followPosition(fit: fit, width: width, visibleHeight: visibleHeight)
      }
      .onChange(of: currentCoordinate?.latitude) {
        guard !userAdjustedViewport else { return }
        followPosition(
          fit: fit,
          width: width,
          visibleHeight: visibleHeight
        )
      }
      .onChange(of: routeProgressFraction) {
        guard !userAdjustedViewport else { return }
        followPosition(
          fit: fit,
          width: width,
          visibleHeight: visibleHeight
        )
      }
      .onChange(of: currentCoordinate == nil) {
        if currentCoordinate == nil {
          userAdjustedViewport = false
          zoom = Self.minimumZoom
          pan = .zero
        }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityIdentifier("whole-shuto-track-map")
    .accessibilityLabel(
      copy.resolve(
        japanese: "\(layout.facilityMarks.count)施設を含む全経路トラックマップ",
        simplifiedChinese: "包含\(layout.facilityMarks.count)个设施的全路线轨迹图",
        english: "Whole-route track map with \(layout.facilityMarks.count) facilities"
      )
    )
  }

  private var copy: KaidoInterfaceText {
    KaidoInterfaceText(locale: interfaceLocale)
  }

  /// Centers the driving frame on the current position at the follow zoom.
  private func followPosition(
    fit: Double,
    width: Double,
    visibleHeight: Double
  ) {
    guard let position = currentTrackPosition, fit > 0 else { return }
    // Keep screen scale through the banner transition. Lead the car slightly
    // along its own occurrence instead of shrinking a long loop at the fork.
    let followZoom = min(Self.maximumZoom, max(Self.followZoom, 1.65 / fit))
    let lookAhead = layout.point(atFraction: position.fraction
      + (showsCurrentProgress ? min(0.035, 750 / max(1, routeDistanceMeters)) : 0))
    let focusX = position.x + (lookAhead.x - position.x) * 0.5
    let focusY = position.y + (lookAhead.y - position.y) * 0.5
    let centerX =
      (width - RouteTrackMapLayout.designWidth * fit * followZoom) / 2
    let centerY =
      (visibleHeight
        - RouteTrackMapLayout.designHeight * fit * followZoom) / 2
    zoom = followZoom
    pan = clampedPan(
      CGSize(
        width: width * 0.5 - centerX - focusX * fit * followZoom,
        height: visibleHeight * 0.52 - centerY
          - focusY * fit * followZoom
      ),
      fit: fit,
      zoom: followZoom,
      width: width,
      visibleHeight: visibleHeight
    )
  }

  // MARK: - Viewport

  private func contentOffset(
    fit: Double,
    zoom: Double,
    pan: CGSize,
    width: Double,
    visibleHeight: Double
  ) -> CGPoint {
    CGPoint(
      x: (width - RouteTrackMapLayout.designWidth * fit * zoom) / 2
        + pan.width,
      y: (visibleHeight - RouteTrackMapLayout.designHeight * fit * zoom)
        / 2 + pan.height
    )
  }

  private func setZoom(
    _ requested: Double,
    anchoredAt anchor: CGPoint,
    from start: (zoom: Double, pan: CGSize),
    fit: Double,
    width: Double,
    visibleHeight: Double,
    overshoots: Bool = false
  ) {
    let lowerZoom =
      overshoots
      ? Self.minimumZoom * (1 - Self.zoomOvershoot) : Self.minimumZoom
    let upperZoom =
      overshoots
      ? Self.maximumZoom * (1 + Self.zoomOvershoot) : Self.maximumZoom
    let newZoom = min(upperZoom, max(lowerZoom, requested))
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
      (width - RouteTrackMapLayout.designWidth * fit * newZoom) / 2
    let centerY =
      (visibleHeight - RouteTrackMapLayout.designHeight * fit * newZoom)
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

  private func panBounds(
    fit: Double,
    zoom: Double,
    width: Double,
    visibleHeight: Double
  ) -> (x: (lower: Double, upper: Double), y: (lower: Double, upper: Double))
  {
    let contentWidth = RouteTrackMapLayout.designWidth * fit * zoom
    let contentHeight = RouteTrackMapLayout.designHeight * fit * zoom
    let baseX = (width - contentWidth) / 2
    let baseY = (visibleHeight - contentHeight) / 2
    let margin = 120.0
    return (
      (-(baseX + contentWidth) + margin, width - baseX - margin),
      (-(baseY + contentHeight) + margin, visibleHeight - baseY - margin)
    )
  }

  private func clampedPan(
    _ pan: CGSize,
    fit: Double,
    zoom: Double,
    width: Double,
    visibleHeight: Double
  ) -> CGSize {
    let bounds = panBounds(
      fit: fit,
      zoom: zoom,
      width: width,
      visibleHeight: visibleHeight
    )
    return CGSize(
      width: min(max(pan.width, bounds.x.lower), bounds.x.upper),
      height: min(max(pan.height, bounds.y.lower), bounds.y.upper)
    )
  }

  /// The pan a live gesture is allowed to reach: past a bound the content
  /// keeps moving, but with rising resistance, so the edge is felt instead
  /// of hit. `clampedPan` then settles it when the finger lifts.
  private func rubberBandedPan(
    _ pan: CGSize,
    fit: Double,
    zoom: Double,
    width: Double,
    visibleHeight: Double
  ) -> CGSize {
    let bounds = panBounds(
      fit: fit,
      zoom: zoom,
      width: width,
      visibleHeight: visibleHeight
    )
    return CGSize(
      width: Self.rubberBanded(
        pan.width,
        lower: bounds.x.lower,
        upper: bounds.x.upper,
        dimension: width
      ),
      height: Self.rubberBanded(
        pan.height,
        lower: bounds.y.lower,
        upper: bounds.y.upper,
        dimension: visibleHeight
      )
    )
  }

  private static func rubberBanded(
    _ value: Double,
    lower: Double,
    upper: Double,
    dimension: Double
  ) -> Double {
    let limit = max(dimension, 1)
    func resisted(_ distance: Double) -> Double {
      let constant = panOvershootConstant
      return (distance * limit * constant) / (limit + constant * distance)
    }
    if value < lower {
      return lower - resisted(lower - value)
    }
    if value > upper {
      return upper + resisted(value - upper)
    }
    return value
  }

  // MARK: - Drawing

  private func draw(
    in context: inout GraphicsContext,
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
    func place(_ x: Double, _ y: Double) -> CGPoint {
      CGPoint(x: offset.x + x * scale, y: offset.y + y * scale)
    }
    func path(_ points: [RouteTrackMapLayout.TrackPoint]) -> Path {
      var path = Path()
      guard let first = points.first else { return path }
      path.move(to: place(first.x, first.y))
      for point in points.dropFirst() {
        path.addLine(to: place(point.x, point.y))
      }
      return path
    }

    let position = currentTrackPosition

    let traveled = position?.fraction ?? 0
    let weightScale = 0.85 + 0.15 * zoom

    // Casing under everything.
    context.stroke(
      path(layout.trackPoints),
      with: .color(Palette.casing),
      style: StrokeStyle(
        lineWidth: 9 * weightScale, lineCap: .round, lineJoin: .round
      )
    )

    if traveled > 0 {
      context.stroke(path(layout.points(fromFraction: 0, toFraction: traveled)),
        with: .color(Palette.label.opacity(0.82)),
        style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round, dash: [7, 6]))
    }

    // Repeated laps overlap. Paint the past first, then the full remaining
    // plan, and finally the near section, so later passes cannot mask it.
    for span in spans where span.endFraction > traveled {
      let start = max(traveled, span.startFraction)
      context.stroke(path(layout.points(fromFraction: start, toFraction: span.endFraction)),
        with: .color(spanColor(span).opacity(position == nil ? 1 : 0.75)),
        style: StrokeStyle(lineWidth: 5 * weightScale, lineCap: .round, lineJoin: .round))
    }
    if position != nil, showsCurrentProgress {
      let horizon = min(1, traveled + min(0.20, 3_000 / max(1, routeDistanceMeters)))
      let near = path(layout.points(fromFraction: traveled, toFraction: horizon))
      context.stroke(near, with: .color(Palette.background),
        style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))
      context.stroke(near, with: .color(Palette.positionCore),
        style: StrokeStyle(lineWidth: 13, lineCap: .round, lineJoin: .round))
      context.stroke(near, with: .color(Palette.baseRoute),
        style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round))
    }

    // Spacing is in screen points. A percentage of a multi-lap plan could
    // previously put the first arrow several kilometres past the vehicle.
    if position == nil || showsCurrentProgress {
      var previous = layout.point(atFraction: traveled)
      var spacing = 21.0
      for next in layout.trackPoints where next.fraction > traveled {
        let dx = (next.x - previous.x) * scale
        let dy = (next.y - previous.y) * scale
        spacing += hypot(dx, dy)
        previous = next
        guard spacing >= 58 else { continue }
        spacing = 0
        let center = place(next.x, next.y)
        var arrow = Path()
        arrow.move(to: CGPoint(x: -3, y: -3.5))
        arrow.addLine(to: CGPoint(x: 1.5, y: 0))
        arrow.addLine(to: CGPoint(x: -3, y: 3.5))
        context.drawLayer { layer in
          layer.translateBy(x: center.x, y: center.y)
          layer.rotate(by: .radians(atan2(dy, dx)))
          layer.stroke(arrow, with: .color(Palette.background),
            style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
      }
    }

    // Checkered start grid across the carriageway at the entrance.
    if let entrance = layout.facilityMarks.first(
      where: { $0.id == entryFacilityID }
    ) {
      let heading = layout.heading(atFraction: entrance.fraction)
      let center = place(entrance.x, entrance.y)
      context.drawLayer { layer in
        layer.translateBy(x: center.x, y: center.y)
        layer.rotate(by: .degrees(heading))
        for column in 0..<2 {
          for row in 0..<6 {
            let cell = CGRect(
              x: Double(column) * 4.6 - 4.6,
              y: Double(row) * 4.6 - 13.8,
              width: 4.6,
              height: 4.6
            )
            layer.fill(
              Path(cell),
              with: .color(
                (column + row) % 2 == 0
                  ? Color.white.opacity(0.92)
                  : KaidoInk.surface
              )
            )
          }
        }
      }
    }

    // Label planning: collision-managed plates beside their route points.
    // The next facility ahead of the driver claims first and carries its
    // remaining distance; junctions outrank ICs and PAs for the rest.
    var occupied: [CGRect] = []
    let topInset =
      labelTopInsetOverride ?? (currentCoordinate == nil ? 96.0 : 200.0)
    func claim(_ rect: CGRect) -> Bool {
      guard rect.minX >= 0, rect.maxX <= width,
        rect.minY > topInset, rect.maxY <= visibleHeight
      else { return false }
      guard !occupied.contains(where: { $0.intersects(rect) }) else {
        return false
      }
      occupied.append(rect)
      return true
    }
    if let position {
      let center = place(position.x, position.y)
      occupied.append(
        CGRect(x: center.x - 16, y: center.y - 16, width: 32, height: 32)
      )
    }

    let nextMark =
      position == nil || !showsCurrentProgress
      ? nil
      : layout.facilityMarks
        .filter { $0.fraction > traveled + 0.002 }
        .min { $0.fraction < $1.fraction }
    let orderedMarks = layout.facilityMarks.sorted { left, right in
      if left.id == nextMark?.id { return true }
      if right.id == nextMark?.id { return false }
      let leftRank = rank(left.kind)
      let rightRank = rank(right.kind)
      if leftRank != rightRank { return leftRank < rightRank }
      return left.fraction < right.fraction
    }

    struct PlacedLabel {
      let text: Text
      let plate: CGRect
      let leaderFrom: CGPoint
      let accent: Color?
    }
    var labels: [PlacedLabel] = []

    let centroidX =
      layout.trackPoints.reduce(0) { $0 + $1.x }
      / Double(max(layout.trackPoints.count, 1))
    for mark in orderedMarks {
      let center = place(mark.x, mark.y)
      let isNext = mark.id == nextMark?.id
      let name = mark.nameJA.replacingOccurrences(of: "JCT・", with: "・")
      let title: String
      if isNext, !showsJunction, !isPositionEstimated, mark.kind != .junction, routeDistanceMeters > 0 {
        let remaining =
          (mark.fraction - traveled) * routeDistanceMeters
        title = "\(distanceText(remaining)) \(name)"
      } else {
        title = name
      }
      let plateWidth = Double(title.count) * 11 + 16
      // Prefer the side away from the loop body so plates sit outside; the
      // next facility may also step above or below so it always lands even
      // when it sits right beside the position marker.
      let outward: Double = mark.x >= centroidX ? 1 : -1
      var candidates: [CGRect] = []
      for side in [outward, -outward] {
        let originX =
          side > 0 ? center.x + 10 : center.x - 10 - plateWidth
        candidates.append(
          CGRect(
            x: originX, y: center.y - 10, width: plateWidth, height: 20
          )
        )
        if isNext || mark.kind == .junction {
          for verticalOffset in [-30.0, 30.0, -52.0, 52.0] {
            candidates.append(
              CGRect(
                x: originX,
                y: center.y - 10 + verticalOffset,
                width: plateWidth,
                height: 20
              )
            )
          }
        }
      }
      guard let plate = candidates.first(where: { claim($0) }) else {
        continue
      }
      let tint: Color =
        switch mark.kind {
        case .junction: Palette.junctionLabel
        case .parkingArea: Palette.pa
        case .interchange: Palette.label
        }
      labels.append(
        PlacedLabel(
          text: Text(title)
            .font(
              .system(
                size: mark.kind == .junction || isNext ? 13 : 11,
                weight: mark.kind == .junction || isNext ? .bold : .semibold
              )
            )
            .foregroundColor(isNext ? Palette.junctionLabel : tint),
          plate: plate,
          leaderFrom: center,
          accent: isNext ? Palette.position : nil
        )
      )
    }

    // Marks above the line work.
    for mark in layout.facilityMarks {
      let center = place(mark.x, mark.y)
      switch mark.kind {
      case .junction:
        var diamond = Path()
        diamond.move(to: CGPoint(x: center.x, y: center.y - 4.2))
        diamond.addLine(to: CGPoint(x: center.x + 4.2, y: center.y))
        diamond.addLine(to: CGPoint(x: center.x, y: center.y + 4.2))
        diamond.addLine(to: CGPoint(x: center.x - 4.2, y: center.y))
        diamond.closeSubpath()
        context.fill(diamond, with: .color(Palette.plate))
        context.stroke(
          diamond,
          with: .color(Palette.junctionLabel),
          style: StrokeStyle(lineWidth: 1.4)
        )
      case .parkingArea:
        let square = Path(
          roundedRect: CGRect(
            x: center.x - 3.6, y: center.y - 3.6, width: 7.2, height: 7.2
          ),
          cornerRadius: 2
        )
        context.fill(square, with: .color(Palette.pa))
        context.draw(
          Text("P")
            .font(.system(size: 5.5, weight: .black))
            .foregroundColor(Palette.background),
          at: center,
          anchor: .center
        )
      case .interchange:
        let dot = Path(
          ellipseIn: CGRect(
            x: center.x - 3, y: center.y - 3, width: 6, height: 6
          )
        )
        context.fill(dot, with: .color(Palette.background))
        context.stroke(
          dot,
          with: .color(Palette.label),
          style: StrokeStyle(lineWidth: 1.4)
        )
      }
    }

    // Plates on top, each with a short leader back to its point.
    for label in labels {
      let plateEdge = CGPoint(
        x: label.leaderFrom.x < label.plate.midX
          ? label.plate.minX : label.plate.maxX,
        y: label.plate.midY
      )
      var leader = Path()
      leader.move(to: label.leaderFrom)
      leader.addLine(to: plateEdge)
      context.stroke(
        leader,
        with: .color(Palette.leader),
        style: StrokeStyle(lineWidth: 1.1)
      )
      context.fill(
        Path(roundedRect: label.plate, cornerRadius: 6),
        with: .color(Palette.plate.opacity(0.88))
      )
      if let accent = label.accent {
        context.stroke(
          Path(roundedRect: label.plate, cornerRadius: 6),
          with: .color(accent),
          style: StrokeStyle(lineWidth: 1.2)
        )
      }
      context.draw(
        label.text,
        at: CGPoint(x: label.plate.minX + 8, y: label.plate.midY),
        anchor: .leading
      )
    }

    // The current position renders last, above every other layer.
    if let position {
      let center = place(position.x, position.y)
      // On a hairpin the tangent hidden underneath the puck can point away
      // from the visible road. Aim at the first point outside its halo.
      let ahead = layout.trackPoints.first { point in
        point.fraction > position.fraction
          && hypot(point.x - position.x, point.y - position.y) * scale >= 21
      } ?? layout.trackPoints.last!
      let heading = atan2(ahead.y - position.y, ahead.x - position.x) * 180 / Double.pi
      let halo = Path(ellipseIn: CGRect(x: center.x - 21, y: center.y - 21, width: 42, height: 42))
      context.fill(halo, with: .color(Palette.position.opacity(0.27)))
      let dot = Path(ellipseIn: CGRect(x: center.x - 13, y: center.y - 13, width: 26, height: 26))
      if !showsCurrentProgress {
        context.fill(dot, with: .color(Palette.background))
        context.stroke(dot, with: .color(Palette.position),
          style: StrokeStyle(lineWidth: 3, dash: [5, 3]))
        context.draw(Text("?").font(.system(size: 15, weight: .bold))
          .foregroundStyle(Palette.position), at: center)
      } else {
        context.fill(dot, with: .color(Palette.positionCore))
        context.stroke(dot, with: .color(Palette.background),
          style: StrokeStyle(lineWidth: 2.5, dash: isPositionEstimated ? [4, 3] : []))
        var arrow = Path()
        arrow.move(to: CGPoint(x: -6.5, y: 6.5))
        arrow.addLine(to: CGPoint(x: 0, y: -9))
        arrow.addLine(to: CGPoint(x: 6.5, y: 6.5))
        arrow.addLine(to: CGPoint(x: 0, y: 3))
        arrow.closeSubpath()
        context.drawLayer { layer in
          layer.translateBy(x: center.x, y: center.y)
          layer.rotate(by: .degrees(heading + 90))
          layer.fill(arrow, with: .color(Palette.background))
        }
      }
    }
  }

  private var currentTrackPosition: RouteTrackMapLayout.TrackPoint? {
    if let routeProgressFraction {
      return layout.point(atFraction: min(1, max(0, routeProgressFraction)))
    }
    return currentCoordinate.map {
      layout.nearestTrackPoint(
        to: RouteTrackMapLayout.GeoPoint(
          latitude: $0.latitude,
          longitude: $0.longitude
        ),
        projector: layout.projector.project
      )
    }
  }

  private func spanColor(_ span: WholeShutoTrackMapSpan) -> Color {
    span.routeID == "B" ? Palette.bayshore : Palette.baseRoute
  }

  private func rank(_ kind: RouteTrackMapLayout.FacilityKind) -> Int {
    switch kind {
    case .junction: 0
    case .parkingArea: 1
    case .interchange: 2
    }
  }

  private func distanceText(_ meters: Double) -> String {
    if meters < 950 {
      return "\(Int((meters / 50).rounded() * 50))m"
    }
    return String(format: "%.1fkm", meters / 1000)
  }
}
