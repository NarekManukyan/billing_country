import 'package:billing_country/billing_country_method_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final MethodChannelBillingCountry platform = MethodChannelBillingCountry();
  const MethodChannel channel = MethodChannel('billing_country');
  final List<MethodCall> log = <MethodCall>[];

  setUp(() {
    log.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          log.add(methodCall);
          return 'USA';
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('getCountryCode invokes the channel and returns the raw code', () async {
    // The method channel returns the raw platform code (unnormalized);
    // normalization happens in the BillingCountry facade.
    expect(await platform.getCountryCode(), 'USA');
    expect(log.single.method, 'getCountryCode');
  });
}
