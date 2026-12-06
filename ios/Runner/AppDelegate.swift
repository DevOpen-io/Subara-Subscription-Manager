import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var liveActivityChannel: AnyObject?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    UNUserNotificationCenter.current().delegate = self
    if #available(iOS 16.2, *),
       let registrar = self.registrar(forPlugin: "LiveActivityChannel") {
      liveActivityChannel = LiveActivityChannel(binaryMessenger: registrar.messenger())
    }
    if let registrar = self.registrar(forPlugin: "AppIconChannel") {
      registerAppIconChannel(messenger: registrar.messenger())
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // Alternate icons are asset-catalog sets named AppIcon_<id> (listed in
  // ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES); "default" is the primary icon.
  private func registerAppIconChannel(messenger: FlutterBinaryMessenger) {
    let prefix = "AppIcon_"
    let channel = FlutterMethodChannel(name: "io.devopen.subzilla/app_icon", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "get":
        let name = UIApplication.shared.alternateIconName
        result(name.map { String($0.dropFirst(prefix.count)) } ?? "default")
      case "set":
        guard let id = call.arguments as? String else {
          result(FlutterError(code: "INVALID_ICON", message: "icon id required", details: nil))
          return
        }
        guard UIApplication.shared.supportsAlternateIcons else {
          result(FlutterError(code: "UNSUPPORTED", message: "alternate icons not supported", details: nil))
          return
        }
        UIApplication.shared.setAlternateIconName(id == "default" ? nil : prefix + id) { error in
          // The completion handler may run off the main thread.
          DispatchQueue.main.async {
            if let error = error {
              result(FlutterError(code: "SET_ICON_FAILED", message: error.localizedDescription, details: nil))
            } else {
              result(nil)
            }
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .sound, .badge])
  }
}
