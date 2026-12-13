import SwiftUI

/// Screen-space marks on the ordered road ahead. The same bend can be
/// traversed several times, so earlier occurrences get the space first.
struct RouteDirectionArrow {
  let center: CGPoint
  let angle: CGFloat

  var footprint: CGRect {
    CGRect(x: center.x - 10, y: center.y - 10, width: 20, height: 20)
  }

  static func layout(
    along points: [CGPoint], in bounds: CGRect, avoiding obstacles: [CGRect]
  ) -> [Self] {
    guard let start = points.first else { return [] }
    let available = bounds.insetBy(dx: 11, dy: 11)
    var arrows: [Self] = []
    let spacing: CGFloat = 68
    var offset: CGFloat = 38
    for (a, b) in zip(points, points.dropFirst()) {
      let dx = b.x - a.x, dy = b.y - a.y
      let length = hypot(dx, dy)
      guard length > 0 else { continue }
      while offset < length {
        let center = CGPoint(x: a.x + dx * offset / length, y: a.y + dy * offset / length)
        let arrow = Self(center: center, angle: atan2(dy, dx))
        // Only the first arrow can sit close to the car. A later lap may
        // approach it from behind over the same visible line.
        guard available.contains(center),
          hypot(center.x - start.x, center.y - start.y) >= (arrows.isEmpty ? 32 : spacing),
          !arrows.contains(where: { hypot(center.x - $0.center.x, center.y - $0.center.y) < 44 }),
          !obstacles.contains(where: { $0.intersects(arrow.footprint) })
        else {
          offset += 5
          continue
        }
        arrows.append(arrow)
        offset += spacing
      }
      offset -= length
    }
    return arrows
  }

  func draw(in context: inout GraphicsContext, emphasized: Bool) {
    var arrow = Path()
    arrow.move(to: CGPoint(x: -7, y: -9))
    arrow.addLine(to: CGPoint(x: 8, y: 0))
    arrow.addLine(to: CGPoint(x: -7, y: 9))
    arrow.addLine(to: CGPoint(x: -3, y: 0))
    arrow.closeSubpath()
    context.drawLayer { layer in
      layer.translateBy(x: center.x, y: center.y)
      layer.rotate(by: .radians(angle))
      if !emphasized { layer.scaleBy(x: 0.78, y: 0.78) }
      layer.fill(arrow, with: .color(.white))
      layer.stroke(arrow, with: .color(KaidoPalette.night.surface.color),
        style: StrokeStyle(lineWidth: 2, lineJoin: .round))
    }
  }
}
