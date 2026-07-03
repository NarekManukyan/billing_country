import Flutter
import StoreKit
import UIKit

public class BillingCountryPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "billing_country", binaryMessenger: registrar.messenger())
    let instance = BillingCountryPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getCountryCode":
      Task {
        let countryCode = await getCountryCode()
        result(countryCode)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Returns the App Store storefront country as an ISO 3166-1 alpha-3 code
  /// (e.g. "USA"). The Dart layer converts this to alpha-2.
  private func getCountryCode() async -> String? {
    if #available(iOS 15.0, *) {
      let storefront = await Storefront.current
      return storefront?.countryCode
    }

    return SKPaymentQueue.default().storefront?.countryCode
  }
}
