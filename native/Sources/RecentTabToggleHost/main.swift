import AppKit
import Darwin
import Foundation
import RecentTabToggleCore

final class HostRuntime: @unchecked Sendable {
  private static let heartbeatTicks = 5

  private let sink = NativeMessageSink()
  private let bus: DistributedEventBus
  private let election: ProcessLeaderElection
  private let registrar: CarbonHotKeyRegistrar
  private let controller: HotKeyActivationController
  private let presence: BrowserPresence
  private let browserBundleID: String?

  private var isLeader = false
  private var forwardedState: HotKeyState?
  private var leadershipTicks = 0
  private var status = LeaderStatusReporter()
  private var workspaceObserver: NSObjectProtocol?
  private var timer: Timer?

  init(environment: [String: String] = ProcessInfo.processInfo.environment) throws {
    let defaultCacheDirectory = FileManager.default.urls(
      for: .cachesDirectory,
      in: .userDomainMask
    )[0].appendingPathComponent("RecentTabToggle", isDirectory: true)
    let coordinationDirectory =
      environment["RTT_COORDINATION_ROOT"]
      .map { URL(fileURLWithPath: $0, isDirectory: true) }
      ?? defaultCacheDirectory
    let namespace =
      environment["RTT_EVENT_NAMESPACE"]
      ?? DistributedEventBus.defaultNamespace
    // Tests pin one never-frontmost application so a run cannot claim the real shortcut.
    let targetBundleIDs =
      environment["RTT_TARGET_BUNDLE_ID"].map { Set([$0]) }
      ?? HotKeyActivationController.supportedBrowserBundleIDs

    // Chromium launches native hosts directly from the browser process.
    let parentBundleID = NSRunningApplication(processIdentifier: getppid())?.bundleIdentifier
    if let parentBundleID,
      HotKeyActivationController.supportedBrowserBundleIDs.contains(parentBundleID)
    {
      browserBundleID = parentBundleID
    } else {
      browserBundleID = nil
      // Without its browser, this host cannot arm the shortcut there; say why.
      FileHandle.standardError.write(
        Data(
          ("Recent Tab Toggle: launched by \(parentBundleID ?? "an unidentified process"), "
            + "not a supported browser; Control + ` stays inactive for it\n").utf8)
      )
    }
    let presence = BrowserPresence(directory: coordinationDirectory)
    self.presence = presence

    bus = DistributedEventBus(namespace: namespace)
    election = try ProcessLeaderElection(
      lockFile: coordinationDirectory.appendingPathComponent("native-host.lock")
    )
    registrar = CarbonHotKeyRegistrar { [bus] in
      bus.broadcastToggle()
    }
    controller = HotKeyActivationController(
      registrar: registrar,
      targetBundleIDs: targetBundleIDs,
      hasConnectedHost: presence.isPresent
    )
  }

  func start() throws {
    bus.onToggle { [sink] in
      Self.sendOrTerminate(["type": "toggle"], to: sink)
    }
    bus.onStatus { [weak self, sink] state in
      // The leader repeats its state as a heartbeat; forward only changes to the browser.
      guard let self, state != self.forwardedState else { return }
      self.forwardedState = state
      Self.sendOrTerminate(
        [
          "type": "status",
          "helper": "connected",
          "hotkey": state.rawValue,
        ], to: sink)
    }
    bus.onStatusRequest { [weak self] in
      guard let self, self.isLeader, let state = self.status.statusForRequest else { return }
      self.bus.broadcastStatus(state)
    }

    try sink.send([
      "type": "status",
      "helper": "connected",
      "hotkey": "unknown",
    ])

    workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didActivateApplicationNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      self?.refreshHotKey()
    }

    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) {
      [weak self] _ in self?.maintainLeadership()
    }
    maintainLeadership()
    monitorBrowserConnection()
  }

  private func maintainLeadership() {
    // Repeated every tick so a removed presence file is restored, like the leader lock.
    if let browserBundleID { presence.announce(browserBundleID) }
    let wasLeader = isLeader
    isLeader = election.tryAcquire()
    if isLeader {
      if !wasLeader {
        // Having heard a state means another host led before and may still hold the hotkey.
        status.beginTerm(
          at: ProcessInfo.processInfo.systemUptime,
          afterPreviousLeader: forwardedState != nil
        )
      }
      // A periodic repeat lets hosts that missed a notification converge.
      leadershipTicks = wasLeader ? (leadershipTicks + 1) % Self.heartbeatTicks : 0
      if leadershipTicks == 0 { status.requestBroadcast() }
      refreshHotKey()
      return
    }
    if wasLeader {
      // The lock file was replaced; the new leader announces the hotkey state.
      controller.deactivate()
      status.endTerm()
    }
    // Older leaders broadcast only changes, so ask until the first state arrives.
    if forwardedState == nil {
      bus.requestStatus()
    }
  }

  private func refreshHotKey() {
    guard isLeader else { return }
    let bundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    // A conflict held during a handover is retried on the next timer tick.
    let reading = controller.update(frontmostBundleID: bundleID)
    if let state = status.observe(reading, at: ProcessInfo.processInfo.systemUptime) {
      bus.broadcastStatus(state)
    }
  }

  private static func sendOrTerminate(
    _ message: [String: String],
    to sink: NativeMessageSink
  ) {
    do {
      try sink.send(message)
    } catch {
      FileHandle.standardError.write(
        Data("Recent Tab Toggle native messaging failed: \(error)\n".utf8)
      )
      exit(EXIT_FAILURE)
    }
  }

  private func monitorBrowserConnection() {
    Thread.detachNewThread {
      while !FileHandle.standardInput.availableData.isEmpty {}
      exit(EXIT_SUCCESS)
    }
  }

  deinit {
    if let workspaceObserver {
      NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver)
    }
    timer?.invalidate()
  }
}

do {
  let application = NSApplication.shared
  application.setActivationPolicy(.prohibited)
  let runtime = try HostRuntime()
  try runtime.start()
  application.run()
} catch {
  FileHandle.standardError.write(
    Data("Recent Tab Toggle helper failed: \(error)\n".utf8)
  )
  exit(EXIT_FAILURE)
}
