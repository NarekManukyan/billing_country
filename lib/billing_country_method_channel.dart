import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'billing_country_platform_interface.dart';

/// An implementation of [BillingCountryPlatform] that uses method channels.
class MethodChannelBillingCountry extends BillingCountryPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('billing_country');

  @override
  Future<String?> getCountryCode() {
    return methodChannel.invokeMethod<String>('getCountryCode');
  }
}
