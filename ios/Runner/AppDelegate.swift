import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var haptics: AppHapticsChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    haptics = AppHapticsChannel(messenger: engineBridge.applicationRegistrar.messenger())
  }
}

/// Dart tarafındaki `AppHaptics` için native haptic kanalı. Flutter'ın `HapticFeedback`'inde
/// olmayan notification (success/error) tiplerini sağlar.
///
/// Xcode projesine ayrı dosya eklemek gerekmesin diye AppDelegate ile aynı dosyada.
final class AppHapticsChannel {
  static let channelName = "zine/haptics"

  private let channel: FlutterMethodChannel

  // Generator'lar bir kez yaratılır; her tetiklemeden sonra prepare() ile Taptic Engine
  // sıcak tutulur.
  private let selection = UISelectionFeedbackGenerator()
  private let light = UIImpactFeedbackGenerator(style: .light)
  private let medium = UIImpactFeedbackGenerator(style: .medium)
  private let notification = UINotificationFeedbackGenerator()

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(nil)
        return
      }
      self.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: FlutterResult) {
    switch call.method {
    case "selection":
      selection.selectionChanged()
      selection.prepare()
    case "light":
      light.impactOccurred()
      light.prepare()
    case "medium":
      medium.impactOccurred()
      medium.prepare()
    case "success":
      notification.notificationOccurred(.success)
      notification.prepare()
    case "error":
      notification.notificationOccurred(.error)
      notification.prepare()
    default:
      result(FlutterMethodNotImplemented)
      return
    }
    result(nil)
  }
}
