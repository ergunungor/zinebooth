import Flutter
import ImageIO
import UIKit
import UniformTypeIdentifiers
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var haptics: AppHapticsChannel?
  private var focus: FocusChannel?
  private var backup: BackupChannel?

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
    backup = BackupChannel(messenger: engineBridge.applicationRegistrar.messenger())
    BackupChannel.shared = backup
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

/// Albüm yedeği (karar 40): `.zinebooth` dosyasını seçtirir ve "Bununla aç" ile gelen
/// dosyayı Dart'a iletir. Dosya her zaman uygulamanın geçici klasörüne kopyalanır; Dart
/// yolu alır, albümü içe aktarır. Gelen dosya bekletilir: Dart hazır olunca `pending`
/// ile alır (soğuk açılışta kaybolmaz).
final class BackupChannel: NSObject, UIDocumentPickerDelegate {
  static let channelName = "zine/backup"
  static let typeIdentifier = "com.ergunungor.zinebooth"
  static weak var shared: BackupChannel?

  /// Kanal kurulmadan gelen dosya (soğuk açılış).
  static var early: URL?

  private let channel: FlutterMethodChannel
  private var pending: String?
  private var pickResult: FlutterResult?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(nil)
        return
      }
      switch call.method {
      case "pick": self.pick(result)
      case "pending":
        if let url = Self.early {
          Self.early = nil
          self.pending = Self.localCopy(of: url)
        }
        result(self.pending)
        self.pending = nil
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Uygulama bir yedek dosyasıyla açıldı.
  static func receive(_ url: URL) {
    guard let channel = shared else {
      early = url
      return
    }
    channel.pending = localCopy(of: url)
    channel.channel.invokeMethod("open", arguments: nil)
  }

  private func pick(_ result: @escaping FlutterResult) {
    guard pickResult == nil, let root = Self.topController() else {
      result(nil)
      return
    }
    var types: [UTType] = [.data]
    if let type = UTType(Self.typeIdentifier) { types = [type] }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
    picker.delegate = self
    pickResult = result
    root.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    let path = urls.first.flatMap { Self.localCopy(of: $0) }
    pickResult?(path)
    pickResult = nil
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pickResult?(nil)
    pickResult = nil
  }

  private static func localCopy(of url: URL) -> String? {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    let target = FileManager.default.temporaryDirectory
      .appendingPathComponent("import-\(UUID().uuidString).zinebooth")
    do {
      try FileManager.default.copyItem(at: url, to: target)
      return target.path
    } catch {
      return nil
    }
  }

  private static func topController() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
    var top = scene?.windows.first { $0.isKeyWindow }?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }
}
