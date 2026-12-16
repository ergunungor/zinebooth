import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  // "Bununla aç" ile gelen albüm yedeği (karar 40).
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    if let url = connectionOptions.urlContexts.first?.url, url.pathExtension == "zinebooth" {
      BackupChannel.receive(url)
    }
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    super.scene(scene, openURLContexts: URLContexts)
    for context in URLContexts where context.url.pathExtension == "zinebooth" {
      BackupChannel.receive(context.url)
    }
  }
}
