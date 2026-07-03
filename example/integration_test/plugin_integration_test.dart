// This is a basic Flutter integration test.
//
// Since integration tests run in a full Flutter application, they can interact
// with the host side of a plugin implementation, unlike Dart unit tests.
//
// For more information about Flutter integration tests, please see
// https://flutter.dev/to/integration-testing

import 'package:billing_country/billing_country.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('getCountryCode returns a valid alpha-2 code or null', (
    WidgetTester tester,
  ) async {
    final String? country = await BillingCountry.getCountryCode();

    // On a real store device this is a 2-letter uppercase ISO code; on
    // emulators / unsupported stores it may be null. Either is acceptable.
    if (country != null) {
      expect(country.length, 2);
      expect(country, country.toUpperCase());
    }
  });

  testWidgets('store matches the running platform', (
    WidgetTester tester,
  ) async {
    expect(BillingCountry.store, isNot(BillingStore.unknown));
  });
}
