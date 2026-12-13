import KaidoAppleAdapters
import SwiftUI

struct TunnelPositioningSettings: View {
  let model: WholeShutoProductModel
  @ObservedObject var adapter: TunnelSpeedAdapter
  @Environment(\.kaidoInterfaceLocale) private var locale
  @AppStorage(WholeShutoProductModel.motionKey) private var useMotion = true
  @AppStorage(WholeShutoProductModel.pressureKey) private var usePressure = false
  @AppStorage(TunnelSpeedAdapter.automaticKey) private var automatic = true
  @State private var checkingPermission = false
  @State private var pressureDenied = false

  private var copy: KaidoInterfaceText { KaidoInterfaceText(locale: locale) }

  var body: some View {
    Form {
      Section {
        Toggle(isOn: $useMotion) {
          Label(copy.resolve(japanese: "固定したiPhoneを使う",
            simplifiedChinese: "使用固定在支架上的 iPhone", english: "Use mounted iPhone"),
            systemImage: "iphone.gen3")
        }
        .disabled(!model.tunnelMotion.available)
        .accessibilityIdentifier("tunnel-motion")
        if useMotion && model.tunnelMotion.supportsPressure {
          Toggle(isOn: Binding(get: { usePressure && model.tunnelMotion.pressureAuthorized },
            set: { setPressure($0) })) {
              Label(copy.resolve(japanese: "気圧による高度補正",
                simplifiedChinese: "气压高度辅助", english: "Barometric altitude"), systemImage: "mountain.2")
            }
            .disabled(checkingPermission)
            .accessibilityIdentifier("tunnel-pressure")
          if pressureDenied {
            Text(copy.resolve(japanese: "設定でモーションとフィットネスへのアクセスを許可してください。",
              simplifiedChinese: "可在系统设置中允许「运动与健身」权限。",
              english: "Allow Motion & Fitness access in Settings."))
              .font(.footnote)
          }
        }
      } header: {
        Text(copy.resolve(japanese: "モーション", simplifiedChinese: "运动传感器", english: "Motion"))
      } footer: {
        Text(model.tunnelMotion.available
          ? copy.resolve(japanese: "画面を車内に向けて縦または横に固定してください。加減速とカーブから走行位置を推定します。推定だけでは分岐を確定しません。",
            simplifiedChinese: "请将手机竖放或横放固定，屏幕朝向车内。根据加减速和弯道估算进度，仅凭估算不会确认分岔。",
            english: "Mount the phone upright, in portrait or landscape, with the screen facing the cabin. Motion and bends help estimate progress. Estimates cannot confirm a fork.")
          : copy.resolve(japanese: "この端末ではモーションを使用できません。",
            simplifiedChinese: "当前设备无法使用运动传感器。", english: "Motion is unavailable on this device."))
      }

      Section {
        Label("CarPlay", systemImage: "car.fill")
          .accessibilityIdentifier("tunnel-accessory")
      } footer: {
        Text(copy.resolve(japanese: "iOSが車載機などから精度の良い速度情報を受け取った場合、自動で使用します。接続だけでは速度を取得できない場合があります。",
          simplifiedChinese: "iOS 提供可靠的车机或其他外接定位设备速度时会自动使用。连接 CarPlay 不保证有车速数据。",
          english: "When iOS supplies reliable speed from a vehicle or another location accessory, it is used automatically. CarPlay alone does not guarantee speed data."))
      }

      Section {
        Toggle(copy.resolve(japanese: "OBD2を自動使用", simplifiedChinese: "自动使用 OBD2",
          english: "Use OBD2 automatically"), isOn: $automatic)
          .accessibilityIdentifier("tunnel-automatic-obd")
        if let id = adapter.selectedID {
          LabeledContent("OBD2", value: String(id.uuidString.suffix(6)))
          Button(copy.resolve(japanese: "接続を解除", simplifiedChinese: "移除适配器",
            english: "Forget adapter"), role: .destructive) { adapter.forget() }
        } else {
          Button { adapter.search() } label: {
            Label(copy.resolve(japanese: "アダプタを検索", simplifiedChinese: "查找适配器",
              english: "Find adapter"), systemImage: "antenna.radiowaves.left.and.right")
          }
          .disabled(!automatic || adapter.state == .scanning || adapter.state == .connecting)
          .accessibilityIdentifier("tunnel-find-obd")
          ForEach(adapter.devices) { device in
            Button("\(device.name) · \(device.id.uuidString.suffix(6))") { adapter.connect(device.id) }
          }
        }
        if let message {
          Text(message).font(.footnote).accessibilityIdentifier("tunnel-obd-status")
        }
      } header: {
        Text("OBD2 · Bluetooth LE")
      } footer: {
        Text(copy.resolve(
          japanese: "高速道路のナビ中、登録済みのアダプタまたはiPhoneに接続済みの対応機器1台から車速を取得します。初回は停車中にBluetoothを許可してください。未接続の場合はELM327互換機器（FFF0）を選択してください。",
          simplifiedChinese: "高速导航时优先使用已选适配器，未选择时自动使用 iPhone 已连接的唯一兼容设备。首次请在停车时允许蓝牙访问。未连接时可手动选择 ELM327 兼容适配器（FFF0）。仅读取车速。",
          english: "On the expressway, use the saved adapter or a single compatible adapter already connected to iOS. Allow Bluetooth while parked. For an unconnected ELM327-compatible adapter (FFF0), select it once. Only speed is read."))
      }
    }
    .navigationTitle(copy.resolve(japanese: "トンネル内の測位", simplifiedChinese: "隧道定位",
      english: "Tunnel positioning"))
    .navigationBarTitleDisplayMode(.inline)
    .onDisappear { if !model.isLiveDrive { adapter.stop() } }
  }

  private func setPressure(_ enabled: Bool) {
    pressureDenied = false
    if !enabled || model.tunnelMotion.pressureAuthorized { usePressure = enabled; return }
    checkingPermission = true
    model.tunnelMotion.requestPressure {
      checkingPermission = false
      usePressure = model.tunnelMotion.pressureAuthorized
      pressureDenied = !usePressure
    }
  }

  private var message: String? {
    switch adapter.state {
    case .idle: nil
    case .scanning: copy.resolve(japanese: "検索中…", simplifiedChinese: "正在搜索…", english: "Searching…")
    case .connecting: copy.resolve(japanese: "車速を確認中…", simplifiedChinese: "正在验证车速…", english: "Verifying speed…")
    case .ready: copy.resolve(japanese: "車速を確認しました", simplifiedChinese: "已验证车速读取", english: "Speed reading verified")
    case .denied: copy.resolve(japanese: "設定でBluetoothを許可してください。", simplifiedChinese: "请在系统设置中允许蓝牙访问。", english: "Allow Bluetooth access in Settings.")
    case .unavailable: copy.resolve(japanese: "Bluetoothまたはアダプタを使用できません。", simplifiedChinese: "蓝牙或适配器不可用。", english: "Bluetooth or adapter unavailable.")
    case .noResponse: copy.resolve(japanese: "対応する車速応答がありません。", simplifiedChinese: "未找到可用的车速响应。", english: "No compatible speed response.")
    }
  }
}
