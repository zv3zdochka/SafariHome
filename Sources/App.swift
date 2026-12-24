import ApplicationServices
import Cocoa

@main
final class LinkApp: NSObject, NSApplicationDelegate {
  private var queue: [URL] = []
  private var busy = false
  private var settingUp = false
  private var exitTask: DispatchWorkItem?
  private var accessTimer: Timer?
  private let workspace = NSWorkspace.shared

  static func main() {
    if CommandLine.arguments.contains("--check-access") {
      // Run with Launch Services to check the app's own grant, not the terminal's.
      print("SafariHome AX:", AXIsProcessTrusted() ? "allowed" : "missing")
      return
    }
    let app = NSApplication.shared
    let routing = LinkApp()
    app.delegate = routing
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(routing) { app.run() }
  }

  private func handles(_ scheme: String) -> Bool {
    guard let url = URL(string: scheme + "://example.com/"),
      let target = workspace.urlForApplication(toOpen: url)
    else { return false }
    return Bundle(url: target)?.bundleIdentifier == Bundle.main.bundleIdentifier
  }

  func applicationDidFinishLaunching(_ notice: Notification) {
    if CommandLine.arguments.contains("--setup") {
      setup()
    } else if !busy && queue.isEmpty {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) { [self] in
        if !busy && exitTask == nil && !settingUp { setup() }
      }
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    if !busy && !settingUp { setup() }
    return false
  }

  func application(_ application: NSApplication, open urls: [URL]) {
    exitTask?.cancel()
    queue += urls.filter(Safari.isLink)
    processNext()
  }

  private func processNext() {
    guard !busy else { return }
    guard !queue.isEmpty else {
      scheduleExit()
      return
    }
    busy = true
    let batch = queue
    queue.removeAll()
    DispatchQueue.global(qos: .userInitiated).async {
      _ = Safari.prepare()
      DispatchQueue.main.async {
        // In private windows or without AX access, preserve normal Safari behavior.
        Safari.forward(batch) { ok in
          DispatchQueue.main.async {
            if !ok {
              self.message(
                "Couldn’t open Safari",
                "Check that Safari is installed and opens normally, then try the link again.")
            }
            self.busy = false
            self.processNext()
          }
        }
      }
    }
  }

  private func scheduleExit() {
    guard !settingUp && !busy else { return }
    exitTask?.cancel()
    let task = DispatchWorkItem { [weak self] in
      guard let self, !self.busy, !self.settingUp, self.queue.isEmpty else { return }
      NSApp.terminate(nil)
    }
    exitTask = task
    DispatchQueue.main.asyncAfter(deadline: .now() + 8, execute: task)
  }

  private func message(_ title: String, _ detail: String) {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = detail
    alert.addButton(withTitle: "OK")
    NSApp.activate()
    alert.runModal()
  }

  private func setup() {
    guard !settingUp else { return }
    settingUp = true
    exitTask?.cancel()
    if AXIsProcessTrusted() {
      register()
      return
    }
    let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    let deadline = Date().addingTimeInterval(300)
    accessTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
      if AXIsProcessTrusted() {
        timer.invalidate()
        self.register()
      } else if Date() > deadline {
        timer.invalidate()
        self.settingUp = false
        self.scheduleExit()
      }
    }
  }
  private func register() {
    let schemes = ["http", "https"]
    guard let scheme = schemes.first(where: { !handles($0) }) else {
      message(
        "SafariHome is ready",
        "Links from other apps now open in your regular Safari tabs. To turn this off, choose Safari in System Settings → Desktop & Dock → Default web browser."
      )
      settingUp = false
      scheduleExit()
      return
    }
    NSApp.activate()
    workspace.setDefaultApplication(at: Bundle.main.bundleURL, toOpenURLsWithScheme: scheme) {
      error in
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
        guard error == nil && self.handles(scheme) else {
          self.message(
            "One more step",
            "Choose SafariHome in System Settings → Desktop & Dock → Default web browser. Safari will still display your pages."
          )
          self.settingUp = false
          self.scheduleExit()
          return
        }
        self.register()
      }
    }
  }
}
