import Cocoa
import FlutterMacOS
import UserNotifications

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationDidFinishLaunching(_ notification: Notification) {
    if #available(macOS 10.14, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    super.applicationDidFinishLaunching(notification)
    DispatchQueue.main.async {
      self.setupBookmarkChannel()
    }
  }

  /// 共享目录跨启动访问：macOS 沙盒需要 security-scoped bookmark
  private func setupBookmarkChannel() {
    guard let controller = NSApplication.shared.windows
      .compactMap({ $0.contentViewController as? FlutterViewController })
      .first else { return }
    let channel = FlutterMethodChannel(
      name: "roost/bookmarks",
      binaryMessenger: controller.engine.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "create":
        guard let path = call.arguments as? String else {
          result(nil)
          return
        }
        let url = URL(fileURLWithPath: path)
        do {
          let data = try url.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil)
          result(data.base64EncodedString())
        } catch {
          result(nil)
        }
      case "resolve":
        guard let b64 = call.arguments as? String,
              let data = Data(base64Encoded: b64) else {
          result(nil)
          return
        }
        var stale = false
        do {
          let url = try URL(
            resolvingBookmarkData: data,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &stale)
          let ok = url.startAccessingSecurityScopedResource()
          result([
            "path": url.path,
            "stale": stale,
            "accessing": ok,
          ])
        } catch {
          result(nil)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
