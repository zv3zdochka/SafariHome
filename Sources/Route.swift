import Cocoa

extension Safari {
  static func wait(_ seconds: TimeInterval, _ predicate: () -> Bool) -> Bool {
    let until = ProcessInfo.processInfo.systemUptime + seconds
    repeat {
      if predicate() { return true }
      Thread.sleep(forTimeInterval: 0.035)
    } while ProcessInfo.processInfo.systemUptime < until
    return false
  }

  static func isLink(_ url: URL) -> Bool {
    if url.isFileURL {
      return (url.host ?? "").isEmpty && ["html", "htm"].contains(url.pathExtension.lowercased())
    }
    return ["https", "http"].contains(url.scheme?.lowercased() ?? "") && !(url.host ?? "").isEmpty
  }

  static func toggleSidebar(_ window: AXUIElement, _ app: AXUIElement) -> Bool {
    if let button = window.kids.first(where: { $0.role == "AXToolbar" })?.find(
      3, { $0.id == "SidebarButton" })
    {
      return button.press()
    }
    guard let bar = app.element("AXMenuBar") else { return false }
    for item in bar.kids {
      if let command = item.kids.first?.kids.first(where: { $0.id == "ShowSidebar" }) {
        return command.press()
      }
    }
    return false
  }
  // Never open a link by typing into a field or manipulating the clipboard.
  // Ask Safari to handle the original URL only after its ungrouped row is active.
  static func prepare() -> String {
    guard let safari = running else { return "launch" }
    guard AXIsProcessTrusted() else { return "no-access" }
    let app = AXUIElementCreateApplication(safari.processIdentifier)
    AXUIElementSetMessagingTimeout(app, 0.8)
    guard let candidate = target(app), let id = candidate.browserID else { return "no-window" }
    let window: AXUIElement
    if candidate.minimized {
      guard
        AXUIElementSetAttributeValue(candidate, "AXMinimized" as CFString, kCFBooleanFalse)
          == .success,
        wait(2, { candidate.attr("AXMinimized") as? Bool == false })
      else { return "minimized" }
      AXUIElementPerformAction(candidate, "AXRaise" as CFString)
      // Re-read the AX tree after the Dock animation. Only operate on the original UUID.
      guard wait(1.5, { target(app)?.browserID == id }),
        let restored = target(app), restored.browserID == id, !restored.minimized
      else { return "restore-failed" }
      window = restored
      Thread.sleep(forTimeInterval: 0.26)
    } else {
      window = candidate
    }
    let wasHidden = window.sidebar == nil
    let started = ProcessInfo.processInfo.systemUptime
    if wasHidden {
      guard toggleSidebar(window, app), wait(1, { window.sidebar != nil }) else {
        return "no-sidebar"
      }
    }
    defer {
      if wasHidden {
        // Safari ignores a second toggle during its opening animation.
        let remaining = 0.42 - (ProcessInfo.processInfo.systemUptime - started)
        if remaining > 0 { Thread.sleep(forTimeInterval: remaining) }
        if window.sidebar != nil {
          _ = toggleSidebar(window, app)
          if !wait(0.7, { window.sidebar == nil }), window.sidebar != nil {
            _ = toggleSidebar(window, app)
          }
        }
      }
    }
    guard let side = window.sidebar, let home = side.home else { return "unknown-window" }
    if side.isHome { return "home" }
    guard side.select(home) else { return "selection-failed" }
    guard wait(1.3, { window.sidebar?.isHome == true }) else { return "timeout" }
    Thread.sleep(forTimeInterval: 0.08)
    guard let front = target(app), front.browserID == id, !front.minimized,
      front.sidebar?.isHome == true
    else { return "window-changed" }
    return "switched"
  }
  static func forward(_ links: [URL], completion: @escaping (Bool) -> Void) {
    let valid = links.filter(isLink)
    guard !valid.isEmpty,
      let browser = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari")
    else {
      completion(false)
      return
    }
    let cfg = NSWorkspace.OpenConfiguration()
    cfg.createsNewApplicationInstance = false
    cfg.activates = true
    NSWorkspace.shared.open(valid, withApplicationAt: browser, configuration: cfg) { _, error in
      completion(error == nil)
    }
  }
}
