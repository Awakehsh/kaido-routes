import Foundation
import KaidoRouting
import SwiftUI

struct WholeShutoJourneyReviewView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.kaidoInterfaceLocale) private var interfaceLocale
  @ObservedObject var model: WholeShutoProductModel
  @ObservedObject var languageSettings: KaidoLanguageSettingsModel
  @ObservedObject var savedRoutes: SavedRouteLibraryModel
  @ObservedObject var placeSearch: WholeShutoPlaceSearchController
  @State private var showsJourneyEnding = false
  /// Starting a live drive also needs the location session, which the
  /// product view owns, so the action is handed in.
  var onStartLiveDrive: () -> Void = {}

  var body: some View {
    VStack(spacing: 0) {
      header

      ScrollView {
        VStack(spacing: 18) {
          journeyMetrics
          routePassport
          Button { showsJourneyEnding = true } label: {
            Label(model.journeyEnding.label(for: interfaceLocale), systemImage: "flag.checkered")
              .frame(maxWidth: .infinity, minHeight: 44)
          }
          .accessibilityIdentifier("whole-shuto-review-edit-ending")
          availabilitySummary
          SavedRouteSavePanel(
            library: savedRoutes,
            routePlan: model.selectedRoute?.routePlan
          ) { displayName in
            savedRoutes.save(
              routePlan: model.selectedRoute?.routePlan,
              displayName: displayName,
              evidenceState: .communityCandidate,
              templateParameters: model.savedRouteTemplateParameters
            )
          }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 18)
      }
      .scrollIndicators(.hidden)

      startAction
    }
    .background(KaidoInk.surfacePanel)
    .presentationDetents([.fraction(0.86), .large])
    .presentationDragIndicator(.visible)
    .presentationCornerRadius(24)
    .presentationBackground(KaidoInk.surfacePanel)
    .presentationContentInteraction(.scrolls)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("whole-shuto-journey-review")
    .onAppear { model.speedAdapter.prepareForCar() }
    .sheet(isPresented: $showsJourneyEnding) {
      WholeShutoJourneyEndingView(model: model, placeSearch: placeSearch)
        .environment(\.kaidoInterfaceLocale, interfaceLocale)
    }
    .onChange(of: model.phase) { _, phase in
      if phase != .review {
        dismiss()
      }
    }
  }

  private var header: some View {
    HStack(alignment: .top, spacing: 12) {
      VStack(alignment: .leading, spacing: 3) {
        Text(
          copy.resolve(
            japanese: "KAIDO · ルートパス",
            simplifiedChinese: "KAIDO · 行程卡",
            english: "KAIDO · ROUTE PASS"
          )
        )
          .font(.system(size: 9, weight: .black, design: .rounded))
          .tracking(1.7)
          .foregroundStyle(KaidoInk.accentWarm)
        Text(
          copy.resolve(
            japanese: "出発前の行程確認",
            simplifiedChinese: "出发前确认行程",
            english: "Review before departure"
          )
        )
        .font(.system(size: 23, weight: .black, design: .rounded))
        .foregroundStyle(KaidoInk.textPrimary)
        Text(
          copy.resolve(
            japanese: model.endsAtParkingArea ? "選んだルートでPAへ向かいます" : "入口から出口まで、選択したルートを固定します",
            simplifiedChinese: model.endsAtParkingArea ? "沿所选路线前往 PA" : "从入口到出口，按你选择的路线预演",
            english: model.endsAtParkingArea ? "Follow your selected route to the PA" : "Preview the exact route you selected from entry to exit"
          )
        )
        .font(.system(size: 11, weight: .bold))
        .foregroundStyle(KaidoInk.textQuiet)
      }

      Spacer(minLength: 8)

      Button {
        dismiss()
      } label: {
        Image(systemName: "xmark")
          .font(.system(size: 12, weight: .black))
          .foregroundStyle(KaidoInk.textPrimary)
          .frame(width: 44, height: 44)
          .background(KaidoInk.surfaceRaised)
          .clipShape(Circle())
          .overlay {
            Circle()
              .stroke(KaidoInk.divider, lineWidth: 1)
          }
      }
      .buttonStyle(.plain)
      .accessibilityLabel(
        copy.resolve(
          japanese: "行程確認を閉じる",
          simplifiedChinese: "关闭行程确认",
          english: "Close journey review"
        )
      )
      .accessibilityIdentifier("whole-shuto-review-close")
    }
    .padding(.horizontal, 18)
    .padding(.top, 20)
    .padding(.bottom, 16)
  }

  private var journeyMetrics: some View {
    HStack(spacing: 10) {
      metric(
        label: copy.resolve(
          japanese: "全行程",
          simplifiedChinese: "全程",
          english: "FULL JOURNEY"
        ),
        value: distanceLabel(model.plannedJourneyDistanceMeters),
        detail: copy.resolve(
          japanese: "地上区間を含む",
          simplifiedChinese: "包含地面接驳",
          english: "Including surface legs"
        ),
        tint: KaidoInk.accentWarm,
        isPending: model.isUpdatingSurfaceRoute,
        accessibilityIdentifier: "whole-shuto-journey-total-distance"
      )
      metric(
        label: copy.resolve(
          japanese: "目安時間",
          simplifiedChinese: "预计用时",
          english: "ESTIMATED TIME"
        ),
        value: durationLabel(model.plannedPreviewDurationSeconds),
        detail: model.usesProviderExpresswayTiming
          ? copy.resolve(
            japanese: "Apple マップの交通情報を含む",
            simplifiedChinese: "含 Apple 地图路况",
            english: "Includes Apple Maps traffic"
          )
          : copy.resolve(
            japanese: "リアルタイム交通を含まない",
            simplifiedChinese: "不含实时路况",
            english: "No realtime traffic"
          ),
        tint: KaidoInk.accentWarm,
        isPending: model.isUpdatingSurfaceRoute,
        accessibilityIdentifier: "whole-shuto-journey-estimated-duration"
      )
    }
  }

  private var routePassport: some View {
    VStack(spacing: 0) {
      endpoint(
        symbol: "location.fill",
        eyebrow: copy.resolve(
          japanese: "出発地",
          simplifiedChinese: "出发地",
          english: "ORIGIN"
        ),
        title: model.origin?.title ?? "—",
        detail: copy.resolve(
          japanese: "地上道路",
          simplifiedChinese: "地面道路",
          english: "Surface road"
        ),
        tint: KaidoInk.accentCool
      )

      surfaceLeg(
        label: copy.resolve(
          japanese: "入口まで",
          simplifiedChinese: "前往入口",
          english: "TO ENTRY"
        ),
        route: model.accessRoute,
        accessibilityIdentifier: "whole-shuto-access-leg"
      )

      endpoint(
        symbol: "arrow.up.right",
        eyebrow: copy.resolve(
          japanese: "入口",
          simplifiedChinese: "入口",
          english: "ENTRY"
        ),
        title: model.driveEntryFacility?.nameJA
          ?? (model.entryIsUnconfirmed
            ? copy.resolve(
              japanese: "入口未確認",
              simplifiedChinese: "入口未确认",
              english: "Entry unconfirmed"
            )
            : "—"),
        detail: model.driveEntryFacility?.entranceDirections
          .joined(separator: " / ") ?? "",
        tint: model.entryIsUnconfirmed
          ? KaidoInk.accentWarm : KaidoInk.accentCool
      )

      expresswayLeg

      if !parkingStopNames.isEmpty {
        HStack(spacing: 12) {
          Text(copy.resolve(japanese: "立ち寄り", simplifiedChinese: "停靠", english: "STOP"))
            .font(.caption)
            .foregroundStyle(.secondary)
          Text(parkingStopNames.joined(separator: "・"))
            .font(.subheadline.bold())
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("whole-shuto-review-parking-stops")
      }

      endpoint(
        symbol: model.endsAtParkingArea ? "parkingsign" : "arrow.up.right",
        eyebrow: copy.resolve(
          japanese: model.endsAtParkingArea ? "目的地" : "出口",
          simplifiedChinese: model.endsAtParkingArea ? "目的地" : "出口",
          english: model.endsAtParkingArea ? "DESTINATION" : "EXIT"
        ),
        title: model.selectedRoute?.destinationNameJA ?? "—",
        detail: model.selectedRoute?.exitFacility?.exitDirections
          .joined(separator: " / ") ?? "",
        tint: KaidoInk.accentClay
      )
      .accessibilityIdentifier("whole-shuto-route-destination")

      if model.requiresSurfaceEgress {
        surfaceLeg(
          label: copy.resolve(
            japanese: "目的地まで",
            simplifiedChinese: "前往目的地",
            english: "TO DESTINATION"
          ),
          route: model.egressRoute,
          accessibilityIdentifier: "whole-shuto-egress-leg"
        )

        endpoint(
          symbol: "flag.checkered",
          eyebrow: copy.resolve(
            japanese: "目的地",
            simplifiedChinese: "目的地",
            english: "DESTINATION"
          ),
          title: model.destination?.title ?? "—",
          detail: copy.resolve(
            japanese: "全行程の終点",
            simplifiedChinese: "完整行程终点",
            english: "End of full journey"
          ),
          tint: KaidoInk.accentClay
        )
      }
    }
    .padding(14)
    .background(KaidoInk.surfaceRaised)
    .clipShape(RoundedRectangle(cornerRadius: 18))
    .overlay {
      RoundedRectangle(cornerRadius: 18)
        .stroke(KaidoInk.divider, lineWidth: 1)
    }
  }

  private var parkingStopNames: [String] {
    let ids = model.selectedRoute?.routePlan.occurrences.compactMap(\.parkingAreaID) ?? []
    var seen: Set<String> = []
    return ids.compactMap { id in
      guard id != model.selectedRoute?.destinationParkingArea?.parkingAreaID, seen.insert(id).inserted else { return nil }
      return model.database.parkingAreas.first { $0.parkingAreaID == id }?.nameJA
    }
  }

  private func endpoint(
    symbol: String,
    eyebrow: String,
    title: String,
    detail: String,
    tint: Color
  ) -> some View {
    HStack(spacing: 12) {
      ZStack {
        Circle()
          .fill(tint)
          .frame(width: 34, height: 34)
        Image(systemName: symbol)
          .font(.system(size: 12, weight: .black))
          .foregroundStyle(KaidoInk.textPrimary)
      }

      VStack(alignment: .leading, spacing: 1) {
        Text(eyebrow)
          .font(.system(size: 8, weight: .black, design: .rounded))
          .tracking(0.7)
          .foregroundStyle(tint)
        Text(title)
          .font(.system(size: 14, weight: .black, design: .rounded))
          .foregroundStyle(KaidoInk.textPrimary)
          .lineLimit(1)
          .minimumScaleFactor(0.72)
        if !detail.isEmpty {
          Text(detail)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(KaidoInk.textQuiet)
            .lineLimit(1)
        }
      }

      Spacer(minLength: 4)
    }
    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
    .accessibilityElement(children: .combine)
  }

  private func surfaceLeg(
    label: String,
    route: WholeShutoSurfaceRoute?,
    accessibilityIdentifier: String
  ) -> some View {
    HStack(spacing: 12) {
      Rectangle()
        .fill(KaidoInk.textSecondary)
        .frame(width: 2, height: 38)
        .padding(.leading, 16)

      VStack(alignment: .leading, spacing: 2) {
        Text(label)
          .font(.system(size: 8, weight: .black, design: .rounded))
          .tracking(0.6)
          .foregroundStyle(KaidoInk.textQuiet)
        Text(
          "\(distanceLabel(route?.distanceMeters)) · "
            + durationLabel(route?.expectedTravelTimeSeconds)
        )
        .font(.system(size: 11, weight: .black, design: .rounded))
        .foregroundStyle(KaidoInk.textPrimary)
      }

      Spacer()
    }
    .frame(height: 46)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(accessibilityIdentifier)
  }

  private var expresswayLeg: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(
          copy.resolve(
            japanese: "選択した高速ルート",
            simplifiedChinese: "已选择的高速路线",
            english: "SELECTED EXPRESSWAY ROUTE"
          )
        )
        .font(.system(size: 8, weight: .black, design: .rounded))
        .tracking(0.7)
        .foregroundStyle(KaidoInk.accentCool)

        Spacer()

        Text(distanceLabel(model.selectedRoute?.distanceMeters))
          .font(.system(size: 11, weight: .black, design: .rounded))
          .foregroundStyle(KaidoInk.textPrimary)
      }

      ScrollView(.horizontal) {
        HStack(spacing: 7) {
          ForEach(
            Array(
              (model.selectedRoute?.routeIDsInOrder ?? []).enumerated()
            ),
            id: \.offset
          ) { index, routeID in
            if index > 0 {
              Image(systemName: "arrow.right")
                .font(.system(size: 9, weight: .black))
                .foregroundStyle(KaidoInk.textQuiet)
            }
            Text(shieldLabel(routeID))
              .font(.system(size: 12, weight: .black, design: .rounded))
              .foregroundStyle(KaidoInk.onShield)
              .padding(.horizontal, 9)
              .frame(height: 30)
              .background(routeColor(routeID))
              .clipShape(RoundedRectangle(cornerRadius: 7))
              .accessibilityLabel(
                routeDisplayLabel(routeID, in: model.database)
              )
          }
        }
      }
      .scrollIndicators(.hidden)
    }
    .padding(12)
    .background(KaidoInk.surface)
    .clipShape(RoundedRectangle(cornerRadius: 13))
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("whole-shuto-expressway-leg")
    .accessibilityValue(
      (model.selectedRoute?.routeIDsInOrder ?? [])
        .map { routeDisplayLabel($0, in: model.database) }
        .joined(separator: " → ")
    )
  }

  private var availabilitySummary: some View {
    VStack(spacing: 0) {
      statusRow(
        symbol: "dot.radiowaves.left.and.right",
        label: copy.resolve(
          japanese: "現在の通行状況",
          simplifiedChinese: "当前通行状态",
          english: "CURRENT PASSAGE"
        ),
        value: copy.resolve(
          japanese: "リアルタイム未確認",
          simplifiedChinese: "实时未确认",
          english: "Realtime unconfirmed"
        ),
        tint: KaidoInk.accentWarm,
        accessibilityIdentifier: "whole-shuto-passage-status",
        accessibilityCode: "REALTIME_UNCONFIRMED"
      )

      Divider()
        .padding(.leading, 42)

      statusRow(
        symbol: "yensign.circle",
        label: copy.resolve(
          japanese: "通行料金",
          simplifiedChinese: "通行费",
          english: "TOLL"
        ),
        value: tariffPresentation.value,
        tint: tariffPresentation.tint,
        accessibilityIdentifier: "whole-shuto-toll-status",
        accessibilityCode: tariffPresentation.accessibilityCode
      )

      Divider()
        .padding(.leading, 42)

      statusRow(
        symbol: "speaker.wave.2.fill",
        label: copy.resolve(
          japanese: "音声案内",
          simplifiedChinese: "导航语音",
          english: "GUIDANCE VOICE"
        ),
        value: copy.languageName(languageSettings.guidanceVoiceLocale),
        tint: KaidoInk.accentWarm,
        accessibilityIdentifier: "whole-shuto-guidance-language",
        accessibilityCode: languageSettings.guidanceVoiceLocale.rawValue
      )
    }
    .padding(.horizontal, 12)
    .background(KaidoInk.surfaceRaised)
    .clipShape(RoundedRectangle(cornerRadius: 16))
    .overlay {
      RoundedRectangle(cornerRadius: 16)
        .stroke(KaidoInk.divider, lineWidth: 1)
    }
  }

  private var tariffPresentation: (
    value: String,
    tint: Color,
    accessibilityCode: String
  ) {
    let evidence = model.activeTariffEvidence
    if model.entryIsUnconfirmed {
      // Priced between toll points: with no known entrance only the cap is
      // honest, and it is labeled as a cap rather than an estimate.
      return (
        copy.resolve(
          japanese: "入口未確認・上限 ¥\(evidence.maximumYen)",
          simplifiedChinese: "入口未确认·上限 ¥\(evidence.maximumYen)",
          english: "Entry unconfirmed · up to ¥\(evidence.maximumYen)"
        ) + " · ETC · \(evidence.checkedAt)",
        KaidoInk.accentWarm,
        "ENTRY_UNCONFIRMED_CAP · \(evidence.checkedAt)"
      )
    }
    guard let band = model.selectedTariffBand else {
      return (
        copy.resolve(
          japanese: "現在の見積もりなし",
          simplifiedChinese: "暂无当前报价",
          english: "No current quote"
        ),
        KaidoInk.textQuiet,
        "UNAVAILABLE"
      )
    }
    let datedSuffix = " · ETC · \(evidence.checkedAt)"
    switch band {
    case .minimum(let yen):
      return (
        copy.resolve(
          japanese: "¥\(yen)・最低料金帯",
          simplifiedChinese: "¥\(yen)·最低费用档",
          english: "¥\(yen) minimum band"
        ) + datedSuffix,
        KaidoInk.accentCool,
        "ACTIVE_MINIMUM_BAND · \(evidence.checkedAt)"
      )
    case .estimated(let yen):
      return (
        copy.resolve(
          japanese: "目安 ¥\(yen)",
          simplifiedChinese: "约 ¥\(yen)",
          english: "≈ ¥\(yen)"
        ) + datedSuffix,
        KaidoInk.accentWarm,
        "ACTIVE_ESTIMATED · \(evidence.checkedAt)"
      )
    case .maximum(let yen):
      return (
        copy.resolve(
          japanese: "¥\(yen)・上限",
          simplifiedChinese: "¥\(yen)·上限",
          english: "¥\(yen) cap"
        ) + datedSuffix,
        KaidoInk.accentCool,
        "ACTIVE_MAXIMUM · \(evidence.checkedAt)"
      )
    }
  }

  private func statusRow(
    symbol: String,
    label: String,
    value: String,
    tint: Color,
    accessibilityIdentifier: String,
    accessibilityCode: String
  ) -> some View {
    HStack(spacing: 10) {
      Image(systemName: symbol)
        .font(.system(size: 12, weight: .bold))
        .foregroundStyle(tint)
        .frame(width: 24)
      Text(label)
        .font(.system(size: 9, weight: .black, design: .rounded))
        .foregroundStyle(KaidoInk.textQuiet)
      Spacer()
      Text(value)
        .font(.system(size: 11, weight: .black, design: .rounded))
        .foregroundStyle(tint)
        .multilineTextAlignment(.trailing)
    }
    .frame(minHeight: 46)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(accessibilityIdentifier)
    .kaidoAccessibilityValue(code: accessibilityCode)
  }

  private var startAction: some View {
    VStack(spacing: 8) {
      if let blockerCode = model.liveNavigationBlockerCode {
        HStack(alignment: .top, spacing: 8) {
          Image(
            systemName:
              blockerCode == WholeShutoProductModel.liveNavigationPreparingCode
              ? "hourglass" : "lock.shield.fill"
          )
          .foregroundStyle(KaidoInk.accentWarm)
          Text(liveNavigationBlockerMessage(blockerCode))
            .fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 9, weight: .bold))
        .foregroundStyle(KaidoInk.textQuiet)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(KaidoInk.accentWarm.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("whole-shuto-live-drive-blocker")
        .kaidoAccessibilityValue(code: blockerCode)
      }

      Button {
        onStartLiveDrive()
      } label: {
        HStack(spacing: 9) {
          Text(
            copy.resolve(
              japanese: "案内を開始",
              simplifiedChinese: "开始导航",
              english: "START NAVIGATION"
            )
          )
          Spacer()
          Image(systemName: "location.north.fill")
        }
        .font(.system(size: 14, weight: .black, design: .rounded))
        .foregroundStyle(KaidoInk.surface)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(KaidoInk.accentWarm)
        .clipShape(RoundedRectangle(cornerRadius: 11))
      }
      .buttonStyle(.plain)
      .disabled(!model.canStartLiveNavigation)
      .opacity(model.canStartLiveNavigation ? 1 : 0.45)
      .accessibilityIdentifier("whole-shuto-start-live-drive")
      .kaidoAccessibilityValue(
        code: model.liveNavigationBlockerCode ?? "AVAILABLE"
      )

      // Route playback is an internal review tool, not a driver feature. It
      // compiles into Debug builds only, so the distributed app offers
      // "start navigation" and nothing that looks like a second way to drive.
      #if DEBUG
        Button {
          model.startNavigationSimulation()
        } label: {
          HStack(spacing: 8) {
            Image(systemName: "play.fill")
              .font(.system(size: 10, weight: .black))
            Text(
              copy.resolve(
                japanese: "走らずにプレビュー（54 km/h 基準・20×）",
                simplifiedChinese: "不开车，先预演（54 km/h 基准 · 20×）",
                english: "Preview without driving (54 km/h reference, 20×)"
              )
            )
            .font(.system(size: 10, weight: .bold))
          }
          .foregroundStyle(
            model.canStartLiveNavigation
              ? KaidoInk.textQuiet
              : KaidoInk.surface
          )
          .frame(maxWidth: .infinity)
          .frame(height: model.canStartLiveNavigation ? 34 : 48)
          .background(
            model.canStartLiveNavigation
              ? Color.clear
              : KaidoInk.accentWarm
          )
          .clipShape(RoundedRectangle(cornerRadius: 11))
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!model.isJourneyReadyForPreview)
        .opacity(model.isJourneyReadyForPreview ? 1 : 0.45)
        .accessibilityIdentifier("whole-shuto-start-simulation")
      #endif

      Text(
        copy.resolve(
          japanese:
            "一般道はMapKitの経路を案内し、高速道路では審査済みの分岐だけを音声案内します。",
          simplifiedChinese:
            "普通道路沿 MapKit 路线导航；进入高速后只播报已审核的分岔。",
          english:
            "Surface guidance follows MapKit; on the expressway, only reviewed junctions are spoken."
        )
      )
      .font(.system(size: 8, weight: .bold))
      .foregroundStyle(KaidoInk.textQuiet)
      .multilineTextAlignment(.center)
    }
    .padding(.horizontal, 18)
    .padding(.top, 12)
    .padding(.bottom, 10)
    .background(KaidoInk.surfacePanel)
    .overlay(alignment: .top) {
      Rectangle()
        .fill(KaidoInk.divider)
        .frame(height: 1)
    }
  }

  private func liveNavigationBlockerMessage(_ code: String) -> String {
    switch code {
    case WholeShutoProductModel.surfaceRoutePreparingCode:
      copy.resolve(
        japanese: "入口までと出口からの一般道ルートを計算しています。",
        simplifiedChinese: "正在计算入口前和出口后的普通道路路线。",
        english: "Calculating local-road routes to the entrance and from the exit."
      )
    case WholeShutoProductModel.liveNavigationPreparingCode:
      copy.resolve(
        japanese: "このルートの完全な経路、分岐案内、復帰経路を確認しています。",
        simplifiedChinese: "正在验证这条路线的完整路径、分岔提示和安全重返路线。",
        english: "Validating this route, its junction guidance, and safe rejoin path."
      )
    case WholeShutoRouteReleaseAuthority.guidanceIncompleteCode:
      copy.resolve(
        japanese: "この経路には未確認の分岐案内があります。実走ナビは開始できません。",
        simplifiedChinese: "这条路线包含尚未完成审查的分岔提示，暂时不能开始实车导航。",
        english:
          "This route contains junction guidance that has not yet been reviewed for live navigation."
      )
    case WholeShutoRouteReleaseAuthority.recoveryUnavailableCode:
      copy.resolve(
        japanese: "この経路には公開済みの安全な復帰経路がありません。",
        simplifiedChinese: "这条路线还没有已发布的安全重返路线。",
        english: "This route does not yet have a released safe-rejoin path."
      )
    default:
      copy.resolve(
        japanese: "この正確な経路は実走ナビに利用できません。",
        simplifiedChinese: "这条精确路线目前不能用于实车导航。",
        english: "This exact route is not available for live navigation."
      )
    }
  }

  private func metric(
    label: String,
    value: String,
    detail: String,
    tint: Color,
    isPending: Bool = false,
    accessibilityIdentifier: String
  ) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Rectangle()
        .fill(tint)
        .frame(width: 30, height: 3)
      Text(label)
        .font(.system(size: 8, weight: .black, design: .rounded))
        .tracking(0.7)
        .foregroundStyle(KaidoInk.textQuiet)
      if isPending {
        ProgressView()
          .controlSize(.small)
          .tint(tint)
          .frame(height: 24, alignment: .leading)
      } else {
        Text(value)
          .font(.system(size: 20, weight: .black, design: .rounded))
          .foregroundStyle(KaidoInk.textPrimary)
      }
      Text(detail)
        .font(.system(size: 8, weight: .bold))
        .foregroundStyle(KaidoInk.textQuiet)
        .lineLimit(1)
        .minimumScaleFactor(0.72)
    }
    .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
    .padding(12)
    .background(KaidoInk.surfaceRaised)
    .clipShape(RoundedRectangle(cornerRadius: 14))
    .overlay {
      RoundedRectangle(cornerRadius: 14)
        .stroke(KaidoInk.divider, lineWidth: 1)
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(accessibilityIdentifier)
    .kaidoAccessibilityValue(
      code: isPending ? "RESOLVING" : value,
      spoken: isPending ? "" : value
    )
  }

  private func distanceLabel(_ value: Double?) -> String {
    guard let value, value.isFinite else { return "—" }
    if value < 1_000 {
      return "\(Int(value.rounded())) m"
    }
    return String(format: "%.1f km", value / 1_000)
  }

  private func durationLabel(_ seconds: Double?) -> String {
    guard let seconds, seconds.isFinite, seconds >= 0 else { return "—" }
    let minutes = max(1, Int(ceil(seconds / 60)))
    if minutes < 60 {
      return copy.resolve(
        japanese: "約 \(minutes) 分",
        simplifiedChinese: "约 \(minutes) 分钟",
        english: "About \(minutes) min"
      )
    }
    let hours = minutes / 60
    let remainder = minutes % 60
    return copy.resolve(
      japanese: "約 \(hours) 時間 \(remainder) 分",
      simplifiedChinese: "约 \(hours) 小时 \(remainder) 分钟",
      english: "About \(hours) hr \(remainder) min"
    )
  }

  private var copy: KaidoInterfaceText {
    KaidoInterfaceText(locale: interfaceLocale)
  }
}
