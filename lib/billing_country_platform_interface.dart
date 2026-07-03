import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'billing_country_method_channel.dart';

abstract class BillingCountryPlatform extends PlatformInterface {
  /// Constructs a BillingCountryPlatform.
  BillingCountryPlatform() : super(token: _token);

  static final Object _token = Object();

  static BillingCountryPlatform _instance = MethodChannelBillingCountry();

  /// The default instance of [BillingCountryPlatform] to use.
  ///
  /// Defaults to [MethodChannelBillingCountry].
  static BillingCountryPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [BillingCountryPlatform] when they
  /// register themselves.
  static set instance(BillingCountryPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Returns the raw billing storefront country code reported by the native
  /// platform.
  ///
  /// - iOS: ISO 3166-1 alpha-3 (StoreKit storefront), e.g. `"USA"`.
  /// - Android: ISO 3166-1 alpha-2 (Google Play billing config, or SIM/locale
  ///   fallback), e.g. `"US"`.
  ///
  /// The higher-level [BillingCountry] facade normalizes this to alpha-2.
  Future<String?> getCountryCode() {
    throw UnimplementedError('getCountryCode() has not been implemented.');
  }
}
