import ApplicationServices
import Cocoa

extension AXUIElement {
  func attr(_ key: String) -> CFTypeRef? {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(self, key as CFString, &value)
    return value
  }
  func element(_ key: String) -> AXUIElement? {
    guard let v = attr(key), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
    return (v as! AXUIElement)
  }
  func string(_ key: String) -> String { attr(key) as? String ?? "" }
  func list(_ key: String) -> [AXUIElement] { attr(key) as? [AXUIElement] ?? [] }
  var kids: [AXUIElement] { list("AXChildren") }
  var id: String { string("AXIdentifier") }
  var role: String { string("AXRole") }
  var level: Int { attr("AXDisclosureLevel") as? Int ?? -1 }
  @discardableResult func press() -> Bool {
    AXUIElementPerformAction(self, "AXPress" as CFString) == .success
  }
  func find(_ depth: Int, _ predicate: (AXUIElement) -> Bool) -> AXUIElement? {
    if predicate(self) { return self }
    guard depth > 0, !["AXWebArea", "AXOutline", "AXTextArea"].contains(role) else { return nil }
    for child in kids {
      if let result = child.find(depth - 1, predicate) { return result }
    }
    return nil
  }
  var sidebar: AXUIElement? {
    guard let split = kids.first(where: { $0.role == "AXSplitGroup" }) else { return nil }
    for scroll in split.kids where scroll.role == "AXScrollArea" {
      if let outline = scroll.kids.first(where: { $0.id == "Sidebar" }) { return outline }
    }
    return nil
  }
  var minimized: Bool { attr("AXMinimized") as? Bool == true }
  var browserID: String? {
    guard id.hasPrefix("SafariWindow?") else { return nil }
    return URLComponents(string: id)?.queryItems?.first(where: { $0.name == "UUID" })?.value
  }
  var groupRow: Bool {
    kids.first?.kids.first?.id.components(separatedBy: "?").first == "SidebarLibraryItemTabGroup"
  }
  var home: AXUIElement? {
    guard let row = list("AXRows").first, row.level == 0, row.groupRow,
      let cell = row.kids.first?.kids.first, cell.id.contains("isPrivate=false"),
      cell.id.contains("isSyncable=false")
    else { return nil }
    return row
  }
  var isHome: Bool {
    guard let first = home, let row = list("AXSelectedRows").first else { return false }
    if CFEqual(first, row) { return true }
    if let parent = row.element("AXDisclosedByRow") { return CFEqual(parent, first) }
    return row.level == 1
      && row.kids.first?.kids.first?.id.components(separatedBy: "?").first
        == "SidebarLibraryItemTab"
  }
  @discardableResult func select(_ row: AXUIElement) -> Bool {
    AXUIElementSetAttributeValue(self, "AXSelectedRows" as CFString, [row] as CFArray) == .success
  }
}
enum Safari {
  static var running: NSRunningApplication? {
    NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Safari").first
  }
  static func windows(_ app: AXUIElement) -> [AXUIElement] {
    app.list("AXWindows").filter { window in
      guard window.browserID != nil, window.attr("AXModal") as? Bool != true,
        window.list("AXSheets").isEmpty
      else { return false }
      let role = window.string("AXSubrole")
      if role == "AXStandardWindow" { return true }
      // Minimized Safari browser windows on macOS 26 can be AXDialog.
      guard role == "AXDialog", window.minimized else { return false }
      let parts = window.kids.map { $0.role }
      return parts.contains("AXSplitGroup") && parts.contains("AXToolbar")
    }
  }

  static func target(_ app: AXUIElement) -> AXUIElement? {
    let candidates = windows(app)
    let visible = candidates.filter { !$0.minimized }
    let pool = visible.isEmpty ? candidates : visible
    return pool.first(where: { $0.attr("AXMain") as? Bool == true }) ?? pool.first
  }
}
