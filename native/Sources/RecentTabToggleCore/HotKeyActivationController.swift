public enum HotKeyState: String, Sendable {
  case active
  case inactive
  case conflict
}

public protocol HotKeyRegistering: AnyObject {
  func register() -> HotKeyState
  func unregister()
}

public final class HotKeyActivationController {
  /// Applications whose focus arms the shortcut. Hosts launched by every supported browser
  /// share one leader, so the leader arms the shortcut for all of them, not only its own.
  public static let supportedBrowserBundleIDs: Set<String> = [
    "com.brave.Browser",  // Brave Stable
    "net.imput.helium",  // Helium
  ]

  private let registrar: HotKeyRegistering
  private let targetBundleIDs: Set<String>
  private let hasConnectedHost: (String) -> Bool
  private var isRegistered = false

  /// - Parameter hasConnectedHost: Whether the extension in that browser can receive the
  ///   shortcut. A browser without it keeps Control + ` for its own pages.
  public init(
    registrar: HotKeyRegistering,
    targetBundleIDs: Set<String> = HotKeyActivationController.supportedBrowserBundleIDs,
    hasConnectedHost: @escaping (String) -> Bool = { _ in true }
  ) {
    self.registrar = registrar
    self.targetBundleIDs = targetBundleIDs
    self.hasConnectedHost = hasConnectedHost
  }

  @discardableResult
  public func update(frontmostBundleID: String?) -> HotKeyState {
    guard let frontmostBundleID, targetBundleIDs.contains(frontmostBundleID),
      hasConnectedHost(frontmostBundleID)
    else {
      deactivate()
      return .inactive
    }

    if isRegistered {
      return .active
    }

    let state = registrar.register()
    isRegistered = state == .active
    return state
  }

  public func deactivate() {
    guard isRegistered else { return }
    registrar.unregister()
    isRegistered = false
  }
}
