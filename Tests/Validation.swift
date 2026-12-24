import Cocoa

@main struct Validation {
  static func main() {
    for s in [
      "https://example.com/#fragment", "http://localhost:3000/a?q=b+c",
      "https://example.com/test?string=%22%3B", "https://example.com/café", "file:///tmp/test.html",
    ] {
      precondition(Safari.isLink(URL(string: s)!))
    }
    for s in [
      "mailto:example@example.com", "data:text/html,hi", "javascript:alert(1)",
      "file:///tmp/test.app", "file://example.com/a.html", "ftp://example.com", "http:/broken",
    ] {
      precondition(!Safari.isLink(URL(string: s)!))
    }
    print("12 input checks passed")
  }
}
