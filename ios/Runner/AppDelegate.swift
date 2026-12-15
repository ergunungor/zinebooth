import Flutter
import ImageIO
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var haptics: AppHapticsChannel?
  private var focus: FocusChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    haptics = AppHapticsChannel(messenger: engineBridge.applicationRegistrar.messenger())
    focus = FocusChannel(messenger: engineBridge.applicationRegistrar.messenger())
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

/// Dart tarafındaki `FocusFinder` için yüz algılama (karar 31). Fotoğrafın küçültülmüş,
/// yönü uygulanmış bir kopyasında yüzleri bulur; hepsini içine alan alanın merkezini
/// sol üstten 0–1 arası [x, y] olarak döner. Yüz yoksa nil. Her şey cihazda.
final class FocusChannel {
  static let channelName = "zine/focus"

  private let channel: FlutterMethodChannel
  private let queue = DispatchQueue(label: "zine.focus", qos: .userInitiated)

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self, call.method == "faces", let path = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.queue.async {
        let point = Self.faceCenter(path: path)
        DispatchQueue.main.async { result(point) }
      }
    }
  }

  private static func faceCenter(path: String) -> [Double]? {
    let url = URL(fileURLWithPath: path) as CFURL
    guard let source = CGImageSourceCreateWithURL(url, nil) else { return nil }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: 1024,
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else { return nil }
    let request = VNDetectFaceRectanglesRequest()
    do {
      try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
    } catch {
      return nil
    }
    guard let faces = request.results, !faces.isEmpty else { return nil }
    var union = faces[0].boundingBox
    for face in faces.dropFirst() { union = union.union(face.boundingBox) }
    // Vision'ın orijini sol alttadır.
    return [Double(union.midX), Double(1 - union.midY)]
  }
}
