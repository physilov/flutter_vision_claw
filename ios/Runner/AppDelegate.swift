import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // Called when Meta AI redirects back to this app via fluttervisionclaw://...
  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    NSLog("[VisionClaw] AppDelegate open url: \(url.absoluteString)")

    // Forward to Flutter method channel so MetaWearablesDat.handleUrl() is called
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "flutter_vision_claw/deep_link",
        binaryMessenger: controller.binaryMessenger
      )
      channel.invokeMethod("onDeepLink", arguments: url.absoluteString)
    }

    // Also forward to super so app_links and other plugins receive it
    return super.application(app, open: url, options: options)
  }
}
