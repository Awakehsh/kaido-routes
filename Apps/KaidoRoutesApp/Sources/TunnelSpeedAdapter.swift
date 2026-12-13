import AVFAudio
import Combine
import CoreBluetooth
import Foundation
import KaidoAppleAdapters

/// The selected ELM327 serial bridge is used only to request vehicle speed.
/// No arbitrary command surface is exposed to settings or navigation.
@MainActor
final class TunnelSpeedAdapter: NSObject, ObservableObject,
  @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate
{
  enum State: Equatable {
    case idle, scanning, connecting, ready, unavailable, denied, noResponse
  }

  struct Device: Identifiable {
    let id: UUID
    let name: String
  }

  @Published private(set) var state = State.idle
  @Published private(set) var devices: [Device] = []
  @Published private(set) var selectedID: UUID?
  static let automaticKey = "app.kaidoroutes.tunnel.automatic-obd"
  private static let selectionKey = "app.kaidoroutes.tunnel.obd"
  private let defaults: UserDefaults
  private let service = CBUUID(string: "FFF0")
  private let notify = CBUUID(string: "FFF1")
  private let write = CBUUID(string: "FFF2")
  private var central: CBCentralManager?
  private var peripheral: CBPeripheral?
  private var characteristic: CBCharacteristic?
  private var timer: Task<Void, Never>?
  private var reader = OBDSpeedReader()
  private var requestedAt: Date?
  private var onSpeed: ((Double, Int) -> Void)?
  private var searching = false

  init(defaults: UserDefaults) {
    self.defaults = defaults
    selectedID = defaults.string(forKey: Self.selectionKey).flatMap(UUID.init(uuidString:))
    super.init()
  }

  private var automatic: Bool { defaults.object(forKey: Self.automaticKey) as? Bool ?? true }

  // A car audio route lets us ask for permission in parked review. It is
  // never evidence of a speed sensor, a transport type, or a fix.
  func prepareForCar() {
    guard automatic, CBCentralManager.authorization == .notDetermined,
      AVAudioSession.sharedInstance().currentRoute.outputs.contains(where: { $0.portType == .carAudio })
    else { return }
    open()
  }

  /// FFF0 is a generic serial bridge. Do not probe arbitrary nearby radios.
  /// Automatic lookup considers only iOS-connected OBD adapters.
  static func automaticID(selected: UUID?, connected: [Device]) -> UUID? {
    if let selected { return selected }
    let candidates = connected.filter { device in
      let name = device.name.uppercased()
      return ["OBD", "ELM327", "VEEPEAK", "VLINKER", "VGATE"].contains { name.contains($0) }
    }
    return candidates.count == 1 ? candidates[0].id : nil
  }

  func search() {
    stop()
    devices = []
    searching = true
    state = .scanning
    open()
  }

  func start(_ receive: @escaping (Double, Int) -> Void) {
    stop()
    guard automatic, CBCentralManager.authorization == .allowedAlways else { return }
    onSpeed = receive
    state = .connecting
    open()
  }

  private func open() {
    if let central {
      centralManagerDidUpdateState(central)
    } else {
      central = CBCentralManager(delegate: self, queue: .main,
        options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }
  }

  func centralManagerDidUpdateState(_ central: CBCentralManager) {
    guard searching || onSpeed != nil || peripheral != nil else { return }
    switch central.state {
    case .unknown, .resetting: return
    case .poweredOn:
      if searching {
        central.scanForPeripherals(withServices: [service])
        after(seconds: 12) { adapter in
          adapter.central?.stopScan()
          adapter.searching = false
          adapter.state = adapter.devices.isEmpty ? .noResponse : .idle
        }
      } else if onSpeed != nil, peripheral == nil {
        central.registerForConnectionEvents(options: [.serviceUUIDs: [service]])
        connectAvailableAdapter()
      }
    case .unauthorized: stop(.denied)
    default: stop(.unavailable)
    }
  }

  private func connectAvailableAdapter() {
    guard let central, central.state == .poweredOn, peripheral == nil, onSpeed != nil else { return }
    let connected = central.retrieveConnectedPeripherals(withServices: [service]).map {
      Device(id: $0.identifier, name: $0.name ?? "")
    }
    guard let id = Self.automaticID(selected: selectedID, connected: connected) else {
      state = .idle
      return
    }
    connect(id)
  }

  func centralManager(_ central: CBCentralManager, connectionEventDidOccur event: CBConnectionEvent,
    for peripheral: CBPeripheral)
  {
    if event == .peerConnected { connectAvailableAdapter() }
  }

  func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
    advertisementData: [String: Any], rssi RSSI: NSNumber)
  {
    guard searching, !devices.contains(where: { $0.id == peripheral.identifier }) else { return }
    let name = peripheral.name ?? advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? "BLE"
    devices.append(Device(id: peripheral.identifier, name: name))
  }

  func connect(_ id: UUID) {
    guard let central, central.state == .poweredOn,
      let device = central.retrievePeripherals(withIdentifiers: [id]).first
    else { stop(.unavailable); return }
    central.stopScan()
    searching = false
    devices = []
    state = .connecting
    peripheral = device
    device.delegate = self
    central.connect(device)
    after(seconds: 12) { $0.stop(.noResponse) }
  }

  func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
    guard self.peripheral === peripheral else { return }
    peripheral.discoverServices([service])
  }

  func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral,
    error: Error?)
  {
    if peripheral === self.peripheral { stop(.unavailable) }
  }

  func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral,
    error: Error?)
  {
    guard peripheral === self.peripheral else { return }
    timer?.cancel()
    requestedAt = nil
    reader = OBDSpeedReader()
    self.peripheral = nil
    characteristic = nil
    state = .unavailable
  }

  func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
    guard peripheral === self.peripheral else { return }
    guard error == nil, let channel = peripheral.services?.first(where: { $0.uuid == service })
    else { stop(.noResponse); return }
    peripheral.discoverCharacteristics([notify, write], for: channel)
  }

  func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService,
    error: Error?)
  {
    guard peripheral === self.peripheral else { return }
    guard error == nil, let chars = service.characteristics,
      let rx = chars.first(where: { $0.uuid == notify && $0.properties.contains(.notify) }),
      let tx = chars.first(where: {
        $0.uuid == write && !$0.properties.intersection([.write, .writeWithoutResponse]).isEmpty
      })
    else { stop(.noResponse); return }
    characteristic = tx
    peripheral.setNotifyValue(true, for: rx)
  }

  func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic,
    error: Error?)
  {
    guard peripheral === self.peripheral, characteristic.uuid == notify else { return }
    guard error == nil, characteristic.isNotifying else { stop(.noResponse); return }
    requestSpeed()
  }

  private func requestSpeed() {
    guard let peripheral, let characteristic, requestedAt == nil else { return }
    requestedAt = Date()
    let type: CBCharacteristicWriteType = characteristic.properties.contains(.write)
      ? .withResponse : .withoutResponse
    peripheral.writeValue(OBDSpeedReader.request, for: characteristic, type: type)
    after(seconds: state == .ready ? 2 : 12) { $0.stop(.noResponse) }
  }

  func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic,
    error: Error?)
  {
    guard peripheral === self.peripheral, characteristic.uuid == notify, let requestedAt else { return }
    guard let bytes = characteristic.value, error == nil else { stop(.noResponse); return }
    switch reader.receive(bytes) {
    case .incomplete: return
    case .invalid: stop(.noResponse)
    case .speed(let speed):
      let now = Date()
      self.requestedAt = nil
      if onSpeed == nil, selectedID != peripheral.identifier {
        selectedID = peripheral.identifier
        defaults.set(peripheral.identifier.uuidString, forKey: Self.selectionKey)
      }
      if state != .ready { state = .ready }
      if (0...1.5).contains(now.timeIntervalSince(requestedAt)) {
        onSpeed?(speed, Int(now.timeIntervalSince1970 * 1_000))
      }
      if onSpeed == nil {
        stop(.ready)
      } else {
        after(seconds: 0.5) { $0.requestSpeed() }
      }
    }
  }

  private func after(seconds: Double, action: @escaping @MainActor (TunnelSpeedAdapter) -> Void) {
    timer?.cancel()
    timer = Task { [weak self] in
      try? await Task.sleep(for: .seconds(seconds))
      guard let self, !Task.isCancelled else { return }
      action(self)
    }
  }

  func forget() {
    stop()
    selectedID = nil
    defaults.removeObject(forKey: Self.selectionKey)
  }

  func stop(_ result: State = .idle) {
    timer?.cancel()
    searching = false
    onSpeed = nil
    if central?.isScanning == true { central?.stopScan() }
    peripheral?.delegate = nil
    if let peripheral { central?.cancelPeripheralConnection(peripheral) }
    peripheral = nil
    characteristic = nil
    reader = OBDSpeedReader()
    requestedAt = nil
    devices = []
    state = result
  }
}
