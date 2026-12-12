import AVFAudio
import KaidoPresentation
import ObjectiveC
import XCTest

@testable import KaidoAppleAdapters

final class GuidanceSpeechProsodyTests: XCTestCase {
  @MainActor
  func testInterruptionDoesNotInventAnEndEvent() {
    let notifications = NotificationCenter()
    let session = AVAudioSession.sharedInstance()
    let output = AVSpeechGuidanceOutput(
      synthesizer: SpeechEngines.original, audioSession: session, notifications: notifications)
    var events: [GuidanceSpeechOutputEvent] = []
    output.eventHandler = { events.append($0) }
    notifications.post(
      name: AVAudioSession.interruptionNotification, object: session,
      userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
    drainMainQueue()
    XCTAssertEqual(events, [.interruptionBegan])
    notifications.post(
      name: AVAudioSession.interruptionNotification, object: session,
      userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue])
    drainMainQueue()
    XCTAssertEqual(events, [.interruptionBegan, .interruptionEnded])
  }

  @MainActor
  func testMediaResetReplacesTheOrphanedSynthesizer() {
    let notifications = NotificationCenter()
    let session = AVAudioSession.sharedInstance()
    let original = SpeechEngines.original
    let replacement = SpeechEngines.replacement
    let output = AVSpeechGuidanceOutput(
      synthesizer: original, audioSession: session,
      synthesizerFactory: { replacement }, notifications: notifications)
    var events: [GuidanceSpeechOutputEvent] = []
    output.eventHandler = { events.append($0) }
    notifications.post(name: AVAudioSession.mediaServicesWereResetNotification, object: session)
    drainMainQueue()
    XCTAssertNil(original.delegate)
    XCTAssertTrue(replacement.delegate === output)
    XCTAssertEqual(events, [.interruptionBegan])
  }

  @MainActor
  func testBluetoothRouteChangeWaitsForRecovery() {
    let notifications = NotificationCenter()
    let session = AVAudioSession.sharedInstance()
    let output = AVSpeechGuidanceOutput(
      synthesizer: SpeechEngines.original, audioSession: session, notifications: notifications)
    var events: [GuidanceSpeechOutputEvent] = []
    output.eventHandler = { events.append($0) }
    notifications.post(
      name: AVAudioSession.routeChangeNotification, object: session,
      userInfo: [
        AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.newDeviceAvailable
          .rawValue
      ])
    drainMainQueue()
    XCTAssertEqual(events, [.interruptionBegan])
  }

  @MainActor
  func testRepeatedOutputChangesReleaseAudioAndDoNotReplaySpokenSteps() throws {
    let session = AVAudioSession.sharedInstance()
    let notifications = NotificationCenter()
    let recorder = AudioSessionRequestRecorder()
    defer { recorder.uninstall() }
    let engine = SilentSynthesizer()
    let output = AVSpeechGuidanceOutput(
      synthesizer: engine, audioSession: session, notifications: notifications)
    let coordinator = try GuidanceSpeechCoordinator(expectedRoutePlanID: "route", output: output)
    defer { coordinator.stop() }

    for index in 0..<50 {
      let command = step(index)
      XCTAssertEqual(coordinator.submitProviderSurface(command), .scheduled(command.identity))
      let active = try XCTUnwrap(engine.utterances.last)
      output.speechSynthesizer(engine, didStart: active)
      XCTAssertEqual(coordinator.status, .speaking(command.identity))
      XCTAssertEqual(recorder.modes.last, .voicePrompt)
      let options = try XCTUnwrap(recorder.options.last)
      XCTAssertTrue(options.contains([.duckOthers, .interruptSpokenAudioAndMixWithOthers]))
      for reason in [AVAudioSession.RouteChangeReason.oldDeviceUnavailable, .newDeviceAvailable] {
        notifications.post(
          name: AVAudioSession.routeChangeNotification, object: session,
          userInfo: [AVAudioSessionRouteChangeReasonKey: reason.rawValue])
      }
      drainMainQueue()
      XCTAssertEqual(coordinator.status, .interrupted)
      XCTAssertEqual(recorder.activations.last, false)
      XCTAssertEqual(recorder.deactivations.last, .notifyOthersOnDeactivation)
      XCTAssertEqual(engine.stopRequests, index + 1)
      XCTAssertEqual(coordinator.submitProviderSurface(command), .suppressed(.duplicate))
      XCTAssertEqual(recorder.activations.last, false)
      output.speechSynthesizer(engine, didFinish: active)
      XCTAssertFalse(coordinator.completedIdentities.contains(command.identity))
    }
    XCTAssertEqual(engine.utterances.count, 50)
    XCTAssertEqual(recorder.deactivations.count, 50)
  }

  @MainActor
  func testInterruptionDuringLeadInAllowsOnlyTheCurrentStepAfterRecovery() throws {
    let session = AVAudioSession.sharedInstance()
    let notifications = NotificationCenter()
    let recorder = AudioSessionRequestRecorder()
    defer { recorder.uninstall() }
    let engine = SilentSynthesizer()
    let output = AVSpeechGuidanceOutput(
      synthesizer: engine, audioSession: session, notifications: notifications)
    let coordinator = try GuidanceSpeechCoordinator(expectedRoutePlanID: "route", output: output)
    defer { coordinator.stop() }
    let first = step(0)
    let next = step(1)
    XCTAssertEqual(coordinator.submitProviderSurface(first), .scheduled(first.identity))
    let obsolete = try XCTUnwrap(engine.utterances.last)
    XCTAssertGreaterThanOrEqual(obsolete.preUtteranceDelay, 0.6)
    notifications.post(
      name: AVAudioSession.interruptionNotification, object: session,
      userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
    drainMainQueue()
    XCTAssertEqual(recorder.activations, [true, false])
    XCTAssertFalse(coordinator.startedIdentities.contains(first.identity))

    recorder.denyActivation = true
    XCTAssertEqual(coordinator.submitProviderSurface(next), .failed(.audioSessionActivationFailed))
    let attempts = recorder.activations.count
    for _ in 0..<100 { _ = coordinator.submitProviderSurface(next) }
    XCTAssertEqual(recorder.activations.count, attempts)
    recorder.denyActivation = false
    notifications.post(
      name: AVAudioSession.interruptionNotification, object: session,
      userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue])
    drainMainQueue()
    XCTAssertEqual(engine.utterances.count, 1)
    XCTAssertEqual(coordinator.submitProviderSurface(next), .scheduled(next.identity))
    let current = try XCTUnwrap(engine.utterances.last)
    output.speechSynthesizer(engine, didStart: current)
    output.speechSynthesizer(engine, didCancel: obsolete)
    XCTAssertEqual(coordinator.status, .speaking(next.identity))
    XCTAssertEqual(recorder.activations.last, true)
    output.speechSynthesizer(engine, didFinish: current)
    XCTAssertEqual(coordinator.status, .idle)
    XCTAssertEqual(
      recorder.deactivations, [.notifyOthersOnDeactivation, .notifyOthersOnDeactivation])
    XCTAssertEqual(engine.spokenTexts, [first.spokenText, next.spokenText])
  }

  private func step(_ index: Int) -> GuidanceSpeechCommand {
    GuidanceSpeechCommand(
      identity: GuidanceSpeechIdentity(
        promptID: "step.\(index)", anchorID: "PROVIDER_SURFACE_STEP",
        anchorOccurrenceID: "step.\(index)"),
      routePlanID: "route", languageCode: "en-US", spokenText: "Instruction \(index)")
  }

  @MainActor
  func testAudioSessionNotificationsPostedOffTheMainThreadAreHandledInOrder() {
    let notifications = NotificationCenter()
    let session = AVAudioSession.sharedInstance()
    let original = SpeechEngines.original
    let replacement = SpeechEngines.replacement
    let output = AVSpeechGuidanceOutput(
      synthesizer: original, audioSession: session,
      synthesizerFactory: { replacement }, notifications: notifications)
    var events: [GuidanceSpeechOutputEvent] = []
    output.eventHandler = { events.append($0) }

    // iOS posts route changes on a secondary thread, e.g. when car Bluetooth connects.
    let posted = expectation(description: "posted off the main thread")
    DispatchQueue.global().async {
      notifications.post(
        name: AVAudioSession.routeChangeNotification, object: session,
        userInfo: [
          AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.newDeviceAvailable
            .rawValue
        ])
      notifications.post(
        name: AVAudioSession.interruptionNotification, object: session,
        userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue])
      notifications.post(name: AVAudioSession.mediaServicesWereResetNotification, object: session)
      posted.fulfill()
    }
    wait(for: [posted], timeout: 5)
    drainMainQueue()

    XCTAssertEqual(events, [.interruptionBegan, .interruptionEnded, .interruptionBegan])
    XCTAssertTrue(output.isInterrupted)
    XCTAssertNil(original.delegate)
    XCTAssertTrue(replacement.delegate === output)
  }

  @MainActor
  func testPreparingSetsTheCategoryAndVoiceWithoutActivatingTheSession() throws {
    let session = AVAudioSession.sharedInstance()
    let recorder = AudioSessionRequestRecorder()
    defer { recorder.uninstall() }
    var voiceLookups: [String] = []
    let synthesizer = SilentSynthesizer()
    let output = AVSpeechGuidanceOutput(
      synthesizer: synthesizer, audioSession: session, notifications: NotificationCenter(),
      preferredVoiceIdentifierProvider: {
        voiceLookups.append($0)
        return nil
      })
    output.prepareAudioSession()
    XCTAssertEqual(recorder.categories, [.playback])
    XCTAssertEqual(recorder.modes, [.voicePrompt])
    XCTAssertEqual(voiceLookups, [])
    output.prepareVoice(languageCode: "ja-JP")
    XCTAssertEqual(voiceLookups, ["ja-JP"])
    XCTAssertEqual(recorder.categories, [.playback])
    XCTAssertEqual(recorder.activations, [])

    // The prompt itself still activates the session.
    try output.speak(
      GuidanceSpeechCommand(
        identity: GuidanceSpeechIdentity(
          promptID: "surface.access.0", anchorID: "PROVIDER_SURFACE_STEP",
          anchorOccurrenceID: "surface.access.0"),
        routePlanID: "route", languageCode: "ja-JP", spokenText: "テスト"))
    XCTAssertEqual(recorder.activations, [true])
    XCTAssertEqual(synthesizer.spokenTexts, ["テスト"])
  }

  @MainActor
  func testStoppingWithNothingSpokenDoesNotWaitOnTheSpeechEngine() {
    let synthesizer = SpeakingStateRecordingSynthesizer()
    let output = AVSpeechGuidanceOutput(
      synthesizer: synthesizer, notifications: NotificationCenter())
    output.stop()
    output.stop()
    XCTAssertEqual(synthesizer.speakingStateReads, 0)
    XCTAssertEqual(synthesizer.stopRequests, 0)
  }

  func testNavigationProsodyPreservesBluetoothLeadIn() {
    let utterance = AVSpeechUtterance(string: "test")
    utterance.applyGuidanceProsody(
      .navigation(languageCode: "ja-JP"), minimumLeadIn: 0.6
    )
    XCTAssertEqual(utterance.preUtteranceDelay, 0.6)
  }

  func testSharedUtteranceConfigurationAppliesTheWholeNavigationProsody() {
    let prosody = GuidanceSpeechProsody.navigation(languageCode: "ja-JP")
    let utterance = AVSpeechUtterance(string: "test")

    utterance.applyGuidanceProsody(prosody)

    XCTAssertEqual(utterance.rate, prosody.rate)
    XCTAssertEqual(utterance.pitchMultiplier, prosody.pitchMultiplier)
    XCTAssertEqual(
      utterance.preUtteranceDelay,
      prosody.preUtteranceDelay
    )
    XCTAssertEqual(
      utterance.postUtteranceDelay,
      prosody.postUtteranceDelay
    )
  }

  /// Runs every main-queue block enqueued before this call, including the
  /// main-actor hop each audio-session notification handler takes.
  @MainActor
  private func drainMainQueue() {
    let drained = expectation(description: "main queue drained")
    DispatchQueue.main.async { drained.fulfill() }
    wait(for: [drained], timeout: 5)
  }
}

/// Records category and activation requests on every AVAudioSession, without
/// reaching the audio server, until `uninstall`. The session is a singleton
/// the app cannot subclass or replace, so the recorder swaps the methods. It
/// also keeps the test off the simulator's audio hardware: a first real
/// category set while speech threads run crashed in TextToSpeech once.
@MainActor
final class AudioSessionRequestRecorder {
  private(set) var categories: [AVAudioSession.Category] = []
  private(set) var modes: [AVAudioSession.Mode] = []
  private(set) var activations: [Bool] = []
  private(set) var options: [AVAudioSession.CategoryOptions] = []
  private(set) var deactivations: [AVAudioSession.SetActiveOptions] = []
  var denyActivation = false
  private var restorations: [(Method, IMP)] = []

  init() {
    let category: @convention(block) (
      AVAudioSession, NSString, NSString, UInt, UnsafeMutablePointer<NSError?>?
    ) -> Bool = { [unowned self] _, category, mode, rawOptions, _ in
      MainActor.assumeIsolated {
        categories.append(AVAudioSession.Category(rawValue: category as String))
        options.append(.init(rawValue: rawOptions))
        modes.append(AVAudioSession.Mode(rawValue: mode as String))
      }
      return true
    }
    let activation: @convention(block) (
      AVAudioSession, Bool, UInt, UnsafeMutablePointer<NSError?>?
    ) -> Bool = { [unowned self] _, active, rawOptions, error in
      let denied = MainActor.assumeIsolated {
        activations.append(active)
        if !active { deactivations.append(.init(rawValue: rawOptions)) }
        return active && denyActivation
      }
      if denied { error?.pointee = NSError(domain: NSOSStatusErrorDomain, code: -1) }
      return !denied
    }
    replace(#selector(AVAudioSession.setCategory(_:mode:options:)), with: category)
    replace(#selector(AVAudioSession.setActive(_:options:)), with: activation)
  }

  func uninstall() {
    for (method, original) in restorations { method_setImplementation(method, original) }
    restorations = []
  }

  private func replace(_ selector: Selector, with block: Any) {
    let method = class_getInstanceMethod(AVAudioSession.self, selector)!
    restorations.append((method, method_getImplementation(method)))
    method_setImplementation(method, imp_implementationWithBlock(block))
  }
}

/// The two engines the tests share: an output's own, and the one a media
/// reset replaces it with. Each engine starts its own speech thread, and
/// several starting at once in a fresh process crashed TextToSpeech (a double
/// free on an AXSpeech thread, 3 in 100 launches of this class), so the tests
/// make only the engines their assertions tell apart. Sharing relies on no
/// test speaking through them: each test's output, the engine's delegate, goes
/// away before the engine, and a delegate freed with a callback still pending
/// crashes TextToSpeech. An output touches its engine only to speak and to
/// stop an utterance it spoke.
@MainActor
private enum SpeechEngines {
  static let original = AVSpeechSynthesizer()
  static let replacement = AVSpeechSynthesizer()
}

/// Takes utterances without speaking them.
private final class SilentSynthesizer: AVSpeechSynthesizer {
  private(set) var utterances: [AVSpeechUtterance] = []
  private(set) var stopRequests = 0
  var spokenTexts: [String] { utterances.map(\.speechString) }

  override func speak(_ utterance: AVSpeechUtterance) {
    utterances.append(utterance)
  }

  override func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool {
    stopRequests += 1
    return true
  }
}

/// Counts the calls that block on, or act on, the speech engine.
private final class SpeakingStateRecordingSynthesizer: AVSpeechSynthesizer {
  private(set) var speakingStateReads = 0
  private(set) var stopRequests = 0

  override var isSpeaking: Bool {
    speakingStateReads += 1
    return super.isSpeaking
  }

  override func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool {
    stopRequests += 1
    return super.stopSpeaking(at: boundary)
  }
}
