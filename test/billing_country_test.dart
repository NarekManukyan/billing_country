import 'package:billing_country/billing_country.dart';
import 'package:billing_country/billing_country_method_channel.dart';
import 'package:billing_country/billing_country_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockBillingCountryPlatform
    with MockPlatformInterfaceMixin
    implements BillingCountryPlatform {
  String? code;
  Object? error;
  int calls = 0;

  @override
  Future<String?> getCountryCode() async {
    calls++;
    if (error != null) throw error!;
    return code;
  }
}

void main() {
  final BillingCountryPlatform initialPlatform = BillingCountryPlatform.instance;

  // Always leave global static state clean between tests.
  tearDown(() {
    BillingCountry.debugStoreOverride = null;
    BillingCountry.resetSupportedCountries();
  });

  test('MethodChannelBillingCountry is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelBillingCountry>());
  });

  // ---------------------------------------------------------------------------
  group('normalizeToAlpha2', () {
    test('maps iOS alpha-3 to alpha-2', () {
      expect(normalizeToAlpha2('USA'), 'US');
      expect(normalizeToAlpha2('GBR'), 'GB');
      expect(normalizeToAlpha2('DEU'), 'DE');
      expect(normalizeToAlpha2('IND'), 'IN');
      expect(normalizeToAlpha2('RUS'), 'RU');
      expect(normalizeToAlpha2('KOR'), 'KR');
    });

    test('is case-insensitive for alpha-3', () {
      expect(normalizeToAlpha2('usa'), 'US');
      expect(normalizeToAlpha2('Gbr'), 'GB');
    });

    test('trims surrounding whitespace', () {
      expect(normalizeToAlpha2('  USA  '), 'US');
      expect(normalizeToAlpha2(' us '), 'US');
    });

    test('passes through Android alpha-2 (uppercased)', () {
      expect(normalizeToAlpha2('US'), 'US');
      expect(normalizeToAlpha2('in'), 'IN');
      expect(normalizeToAlpha2('Ru'), 'RU');
    });

    test('returns null for null / empty / whitespace', () {
      expect(normalizeToAlpha2(null), isNull);
      expect(normalizeToAlpha2(''), isNull);
      expect(normalizeToAlpha2('   '), isNull);
    });

    test('returns null for unknown or wrong-length codes', () {
      expect(normalizeToAlpha2('ZZZ'), isNull); // 3 letters, not assigned
      expect(normalizeToAlpha2('X'), isNull); // 1 letter
      expect(normalizeToAlpha2('QUUX'), isNull); // 4 letters
    });
  });

  // ---------------------------------------------------------------------------
  group('kAlpha3ToAlpha2 map', () {
    test('has the full ISO 3166-1 set', () {
      expect(kAlpha3ToAlpha2.length, 249);
    });

    test('every key is 3 letters and value is 2 letters', () {
      for (final MapEntry<String, String> e in kAlpha3ToAlpha2.entries) {
        expect(e.key.length, 3, reason: e.key);
        expect(e.value.length, 2, reason: e.value);
        expect(e.key, e.key.toUpperCase());
        expect(e.value, e.value.toUpperCase());
      }
    });

    test('alpha-2 values are unique (no accidental duplicates)', () {
      expect(kAlpha3ToAlpha2.values.toSet().length, 249);
    });
  });

  // ---------------------------------------------------------------------------
  group('store', () {
    test('is unknown on a non-store host by default', () {
      expect(BillingCountry.store, BillingStore.unknown);
    });

    test('honours the debug override', () {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      expect(BillingCountry.store, BillingStore.appStore);
      BillingCountry.debugStoreOverride = BillingStore.playStore;
      expect(BillingCountry.store, BillingStore.playStore);
    });
  });

  // ---------------------------------------------------------------------------
  group('getCountryCode', () {
    late MockBillingCountryPlatform fake;

    setUp(() {
      fake = MockBillingCountryPlatform();
      BillingCountryPlatform.instance = fake;
    });

    test('returns null and skips the platform when store is unknown', () async {
      BillingCountry.debugStoreOverride = BillingStore.unknown;
      fake.code = 'USA';
      expect(await BillingCountry.getCountryCode(), isNull);
      expect(fake.calls, 0);
    });

    test('normalizes iOS alpha-3 to alpha-2', () async {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      fake.code = 'USA';
      expect(await BillingCountry.getCountryCode(), 'US');
      fake.code = 'GBR';
      expect(await BillingCountry.getCountryCode(), 'GB');
    });

    test('passes through Android alpha-2', () async {
      BillingCountry.debugStoreOverride = BillingStore.playStore;
      fake.code = 'IN';
      expect(await BillingCountry.getCountryCode(), 'IN');
    });

    test('returns null when the platform returns null', () async {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      fake.code = null;
      expect(await BillingCountry.getCountryCode(), isNull);
    });

    test('returns null for an unrecognized code', () async {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      fake.code = 'ZZZ';
      expect(await BillingCountry.getCountryCode(), isNull);
    });

    test('swallows PlatformException and returns null', () async {
      BillingCountry.debugStoreOverride = BillingStore.playStore;
      fake.error = PlatformException(code: 'x');
      expect(await BillingCountry.getCountryCode(), isNull);
    });

    test('swallows MissingPluginException and returns null', () async {
      BillingCountry.debugStoreOverride = BillingStore.playStore;
      fake.error = MissingPluginException('no impl');
      expect(await BillingCountry.getCountryCode(), isNull);
    });
  });

  // ---------------------------------------------------------------------------
  group('isUnitedStates', () {
    late MockBillingCountryPlatform fake;

    setUp(() {
      fake = MockBillingCountryPlatform();
      BillingCountryPlatform.instance = fake;
      BillingCountry.debugStoreOverride = BillingStore.appStore;
    });

    test('true when storefront is US (alpha-3 USA)', () async {
      fake.code = 'USA';
      expect(await BillingCountry.isUnitedStates(), isTrue);
    });

    test('false for other storefronts', () async {
      fake.code = 'GBR';
      expect(await BillingCountry.isUnitedStates(), isFalse);
    });

    test('false when unavailable', () async {
      fake.code = null;
      expect(await BillingCountry.isUnitedStates(), isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  group('isExternalPaymentSupported', () {
    test('checks the App Store list when store is appStore', () {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      expect(BillingCountry.isExternalPaymentSupported('US'), isTrue);
      expect(BillingCountry.isExternalPaymentSupported('IN'), isFalse);
    });

    test('checks the Play Store list when store is playStore', () {
      BillingCountry.debugStoreOverride = BillingStore.playStore;
      expect(BillingCountry.isExternalPaymentSupported('IN'), isTrue);
      expect(BillingCountry.isExternalPaymentSupported('RU'), isTrue);
      expect(BillingCountry.isExternalPaymentSupported('US'), isFalse);
    });

    test('is case-insensitive', () {
      BillingCountry.debugStoreOverride = BillingStore.playStore;
      expect(BillingCountry.isExternalPaymentSupported('in'), isTrue);
    });

    test('always false when store is unknown', () {
      BillingCountry.debugStoreOverride = BillingStore.unknown;
      expect(BillingCountry.isExternalPaymentSupported('US'), isFalse);
      expect(BillingCountry.isExternalPaymentSupported('IN'), isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  group('isExternalPaymentSupportedHere', () {
    late MockBillingCountryPlatform fake;

    setUp(() {
      fake = MockBillingCountryPlatform();
      BillingCountryPlatform.instance = fake;
    });

    test('true when resolved country is in the current store list', () async {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      fake.code = 'USA'; // -> US, in App Store default list
      expect(await BillingCountry.isExternalPaymentSupportedHere(), isTrue);
    });

    test('false when resolved country is not supported', () async {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      fake.code = 'GBR'; // -> GB, not in default list
      expect(await BillingCountry.isExternalPaymentSupportedHere(), isFalse);
    });

    test('false when country cannot be resolved', () async {
      BillingCountry.debugStoreOverride = BillingStore.playStore;
      fake.code = null;
      expect(await BillingCountry.isExternalPaymentSupportedHere(), isFalse);
    });

    test('false when store is unknown', () async {
      BillingCountry.debugStoreOverride = BillingStore.unknown;
      fake.code = 'USA';
      expect(await BillingCountry.isExternalPaymentSupportedHere(), isFalse);
    });
  });

  // ---------------------------------------------------------------------------
  group('supportedCountriesForCurrentStore', () {
    test('returns the App Store list when store is appStore', () {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      expect(
        BillingCountry.supportedCountriesForCurrentStore(),
        BillingCountry.defaultAppStoreCountries,
      );
    });

    test('returns the Play Store list when store is playStore', () {
      BillingCountry.debugStoreOverride = BillingStore.playStore;
      expect(
        BillingCountry.supportedCountriesForCurrentStore(),
        BillingCountry.defaultPlayStoreCountries,
      );
    });

    test('is empty when store is unknown', () {
      BillingCountry.debugStoreOverride = BillingStore.unknown;
      expect(BillingCountry.supportedCountriesForCurrentStore(), isEmpty);
    });

    test('is unmodifiable', () {
      BillingCountry.debugStoreOverride = BillingStore.appStore;
      final Set<String> set = BillingCountry.supportedCountriesForCurrentStore();
      expect(() => set.add('ZZ'), throwsUnsupportedError);
    });
  });

  // ---------------------------------------------------------------------------
  group('defaults', () {
    test('App Store default is US', () {
      expect(BillingCountry.defaultAppStoreCountries, <String>{'US'});
    });

    test('Play Store default includes India and Russia', () {
      expect(BillingCountry.defaultPlayStoreCountries, contains('IN'));
      expect(BillingCountry.defaultPlayStoreCountries, contains('RU'));
      expect(BillingCountry.defaultPlayStoreCountries, contains('KR'));
    });

    test('getters expose current per-store lists', () {
      expect(
        BillingCountry.appStoreSupportedCountries,
        BillingCountry.defaultAppStoreCountries,
      );
      expect(
        BillingCountry.playStoreSupportedCountries,
        BillingCountry.defaultPlayStoreCountries,
      );
    });

    test('per-store getters are unmodifiable', () {
      expect(
        () => BillingCountry.appStoreSupportedCountries.add('ZZ'),
        throwsUnsupportedError,
      );
    });
  });

  // ---------------------------------------------------------------------------
  group('setSupportedCountries', () {
    test('replaces only the given store and uppercases codes', () {
      BillingCountry.setSupportedCountries(playStore: <String>{'in', 'br'});
      expect(BillingCountry.playStoreSupportedCountries, <String>{'IN', 'BR'});
      expect(
        BillingCountry.appStoreSupportedCountries,
        BillingCountry.defaultAppStoreCountries,
      );
    });

    test('can set both stores at once', () {
      BillingCountry.setSupportedCountries(
        appStore: <String>{'fr'},
        playStore: <String>{'br'},
      );
      expect(BillingCountry.appStoreSupportedCountries, <String>{'FR'});
      expect(BillingCountry.playStoreSupportedCountries, <String>{'BR'});
    });

    test('passing neither store leaves both unchanged', () {
      BillingCountry.setSupportedCountries();
      expect(
        BillingCountry.appStoreSupportedCountries,
        BillingCountry.defaultAppStoreCountries,
      );
      expect(
        BillingCountry.playStoreSupportedCountries,
        BillingCountry.defaultPlayStoreCountries,
      );
    });

    test('resetSupportedCountries restores defaults', () {
      BillingCountry.setSupportedCountries(
        appStore: <String>{'FR'},
        playStore: <String>{'BR'},
      );
      BillingCountry.resetSupportedCountries();
      expect(
        BillingCountry.appStoreSupportedCountries,
        BillingCountry.defaultAppStoreCountries,
      );
      expect(
        BillingCountry.playStoreSupportedCountries,
        BillingCountry.defaultPlayStoreCountries,
      );
    });
  });

  // ---------------------------------------------------------------------------
  group('updateFromJson', () {
    test('applies both store lists, uppercased', () {
      final bool ok = BillingCountry.updateFromJson(<String, dynamic>{
        'appStore': <dynamic>['us', 'ca'],
        'playStore': <dynamic>['in', 'ru', 'kr'],
      });
      expect(ok, isTrue);
      expect(BillingCountry.appStoreSupportedCountries, <String>{'US', 'CA'});
      expect(BillingCountry.playStoreSupportedCountries, <String>{
        'IN',
        'RU',
        'KR',
      });
    });

    test('applies only present keys, leaves others unchanged', () {
      BillingCountry.updateFromJson(<String, dynamic>{
        'playStore': <dynamic>['br'],
      });
      expect(
        BillingCountry.appStoreSupportedCountries,
        BillingCountry.defaultAppStoreCountries,
      );
      expect(BillingCountry.playStoreSupportedCountries, <String>{'BR'});
    });

    test('deduplicates case variants', () {
      BillingCountry.updateFromJson(<String, dynamic>{
        'appStore': <dynamic>['us', 'US', 'Us'],
      });
      expect(BillingCountry.appStoreSupportedCountries, <String>{'US'});
    });

    test('ignores non-string and blank entries', () {
      BillingCountry.updateFromJson(<String, dynamic>{
        'appStore': <dynamic>['US', 123, null, ' ', ''],
      });
      expect(BillingCountry.appStoreSupportedCountries, <String>{'US'});
    });

    test('an explicit empty array clears a store', () {
      BillingCountry.updateFromJson(<String, dynamic>{
        'playStore': <dynamic>[],
      });
      expect(BillingCountry.playStoreSupportedCountries, isEmpty);
    });

    test('a non-list value is treated as absent', () {
      final bool ok = BillingCountry.updateFromJson(<String, dynamic>{
        'appStore': 'US', // not a list -> ignored
        'playStore': <dynamic>['BR'],
      });
      expect(ok, isTrue);
      expect(
        BillingCountry.appStoreSupportedCountries,
        BillingCountry.defaultAppStoreCountries,
      );
      expect(BillingCountry.playStoreSupportedCountries, <String>{'BR'});
    });

    test('returns false and changes nothing for no recognized keys', () {
      expect(
        BillingCountry.updateFromJson(<String, dynamic>{'foo': 1}),
        isFalse,
      );
      expect(
        BillingCountry.appStoreSupportedCountries,
        BillingCountry.defaultAppStoreCountries,
      );
    });
  });

  // ---------------------------------------------------------------------------
  group('updateFromRemote', () {
    test('parses a JSON string and applies it', () async {
      final bool ok = await BillingCountry.updateFromRemote(
        () async => '{"appStore":["US"],"playStore":["IN","RU"]}',
      );
      expect(ok, isTrue);
      expect(BillingCountry.playStoreSupportedCountries, <String>{'IN', 'RU'});
    });

    test('returns false for null / empty / whitespace payloads', () async {
      expect(await BillingCountry.updateFromRemote(() async => null), isFalse);
      expect(await BillingCountry.updateFromRemote(() async => ''), isFalse);
      expect(await BillingCountry.updateFromRemote(() async => '   '), isFalse);
    });

    test('returns false for non-JSON and non-object JSON', () async {
      expect(
        await BillingCountry.updateFromRemote(() async => 'not json'),
        isFalse,
      );
      // Valid JSON but an array, not an object.
      expect(
        await BillingCountry.updateFromRemote(() async => '["US"]'),
        isFalse,
      );
    });

    test('returns false when the fetcher throws', () async {
      expect(
        await BillingCountry.updateFromRemote(() async => throw Exception('x')),
        isFalse,
      );
    });

    test('leaves config untouched after any failure', () async {
      await BillingCountry.updateFromRemote(() async => 'not json');
      expect(
        BillingCountry.playStoreSupportedCountries,
        BillingCountry.defaultPlayStoreCountries,
      );
    });
  });
}
