import Foundation

/// Generic ELM327 bridge, default header-free replies. One read-only PID,
/// one in-flight request, no adapter configuration or vehicle writes.
public struct OBDSpeedReader: Sendable {
  public static let request = Data("010D\r".utf8)
  private var buffer = Data()
  public init() {}

  public enum Response: Equatable, Sendable {
    case incomplete
    case invalid
    case speed(Double)
  }

  public mutating func receive(_ data: Data) -> Response {
    guard buffer.count + data.count <= 256 else {
      buffer.removeAll()
      return .invalid
    }
    buffer.append(data)
    guard buffer.contains(62) else { return .incomplete }
    defer { buffer.removeAll() }
    guard let text = String(data: buffer, encoding: .ascii),
      text.trimmingCharacters(in: .whitespacesAndNewlines).last == ">",
      text.filter({ $0 == ">" }).count == 1
    else { return .invalid }
    let lines = text.uppercased().replacingOccurrences(of: " ", with: "")
      .replacingOccurrences(of: "SEARCHING...", with: "")
      .replacingOccurrences(of: ">", with: "")
      .split(whereSeparator: { $0.isNewline }).filter { $0 != "010D" }
    guard lines.count == 1, let line = lines.first,
      line.count == 6, line.hasPrefix("410D"), line.suffix(2).allSatisfy(\.isHexDigit),
      let kmh = UInt8(line.suffix(2), radix: 16), kmh <= 180
    else { return .invalid }
    return .speed(Double(kmh) / 3.6)
  }
}
