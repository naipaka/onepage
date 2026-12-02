import Flutter
import StoreKit
import UIKit

/// Starts the review flow of the App Store.
public final class StoreReviewPlugin: NSObject, FlutterPlugin, StoreReviewHostApi {
  private let registrar: FlutterPluginRegistrar

  private init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = StoreReviewPlugin(registrar: registrar)
    registrar.publish(instance)
    StoreReviewHostApiSetup.register(api: instance, registrar: registrar)
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    StoreReviewHostApiSetup.unregister(api: self, registrar: registrar)
  }

  func requestReview() async throws -> Bool {
    await MainActor.run {
      guard let scene = registrar.viewController?.view.window?.windowScene else {
        return false
      }
      if #available(iOS 16.0, *) {
        AppStore.requestReview(in: scene)
      } else {
        SKStoreReviewController.requestReview(in: scene)
      }
      return true
    }
  }
}
