import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'billing_country_platform_interface.dart';
import 'src/iso_country_codes.dart';

export 'src/iso_country_codes.dart' show normalizeToAlpha2, kAlpha3ToAlpha2;

/// Fetches a raw JSON config string (e.g. from Firebase Remote Config, an HTTP
/// endpoint, Supabase, ...) for [BillingCountry.updateFromRemote].
typedef BillingConfigFetcher = Future<String?> Function();

/// The app store / billing platform an app is distributed and billed through.
enum BillingStore {
  /// Apple App Store (iOS / iPadOS).
  appStore,

  /// Google Play Store (Android).
  playStore,

  /// Neither store (desktop, web, tests, ...).
  unknown,
}

/// Cross-platform access to the current billing storefront country, plus a
/// configurable helper for gating third-party / external payment flows.
///
/// This plugin only reports *where the user is billed* and lets you check that
/// against a list *you* configure. It does NOT decide payment eligibility —
/// Apple and Google decide that per program, app category, and date. Treat the
/// built-in country lists as illustrative defaults, not legal advice.
class BillingCountry {
  BillingCountry._();

  /// Illustrative default App Store countries where an external purchase link /
  /// alternative payment is commonly available. Override with
  /// [setSupportedCountries].
  static const Set<String> defaultAppStoreCountries = <String>{'US'};

  /// Illustrative default Google Play countries where alternative / user-choice
  /// billing is commonly available. Override with [setSupportedCountries].
  static const Set<String> defaultPlayStoreCountries = <String>{
    'IN', // India (post-CCI alternative billing)
    'RU', // Russia (Google Play billing unavailable; external payment)
    'KR', // South Korea (user-choice billing law)
  };

  static Set<String> _appStoreCountries = <String>{...defaultAppStoreCountries};
  static Set<String> _playStoreCountries = <String>{
    ...defaultPlayStoreCountries,
  };

  /// Test-only override for [store]. When non-null, [store] returns this value
  /// instead of deriving it from the host platform. Reset to `null` after use.
  @visibleForTesting
  static BillingStore? debugStoreOverride;

  /// The billing store for the current platform.
  static BillingStore get store {
    if (debugStoreOverride != null) return debugStoreOverride!;
    if (Platform.isIOS) return BillingStore.appStore;
    if (Platform.isAndroid) return BillingStore.playStore;
    return BillingStore.unknown;
  }

  /// Returns the billing storefront country as an ISO 3166-1 alpha-2 code
  /// (e.g. `"US"`, `"IN"`, `"RU"`).
  ///
  /// - iOS: the App Store storefront country from StoreKit, converted from
  ///   alpha-3 to alpha-2.
  /// - Android: the Google Play billing country from
  ///   `getBillingConfigAsync`, falling back to SIM / device locale when Play
  ///   billing is unavailable.
  ///
  /// Returns `null` on unsupported platforms or when the storefront cannot be
  /// resolved. Never throws.
  static Future<String?> getCountryCode() async {
    if (store == BillingStore.unknown) return null;

    try {
      final String? raw = await BillingCountryPlatform.instance.getCountryCode();
      return normalizeToAlpha2(raw);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Convenience helper: `true` when the billing storefront is the United
  /// States. `false` on other/unknown storefronts.
  static Future<bool> isUnitedStates() async {
    return (await getCountryCode()) == 'US';
  }

  /// Overrides the configured supported-country lists per store.
  ///
  /// Only the stores you pass are replaced; omit one to leave it unchanged.
  /// Codes must be ISO 3166-1 alpha-2 and are normalized to uppercase.
  static void setSupportedCountries({
    Set<String>? appStore,
    Set<String>? playStore,
  }) {
    if (appStore != null) {
      _appStoreCountries = appStore.map((String c) => c.toUpperCase()).toSet();
    }
    if (playStore != null) {
      _playStoreCountries =
          playStore.map((String c) => c.toUpperCase()).toSet();
    }
  }

  /// Resets both supported-country lists back to the library defaults.
  static void resetSupportedCountries() {
    _appStoreCountries = <String>{...defaultAppStoreCountries};
    _playStoreCountries = <String>{...defaultPlayStoreCountries};
  }

  /// The currently configured App Store supported countries (unmodifiable).
  static Set<String> get appStoreSupportedCountries =>
      Set<String>.unmodifiable(_appStoreCountries);

  /// The currently configured Play Store supported countries (unmodifiable).
  static Set<String> get playStoreSupportedCountries =>
      Set<String>.unmodifiable(_playStoreCountries);

  /// Applies a remote-config map of the shape:
  ///
  /// ```json
  /// { "appStore": ["US"], "playStore": ["IN", "RU", "KR"] }
  /// ```
  ///
  /// - Only keys that are present *and* hold a JSON array are applied; a store
  ///   omitted from the map is left unchanged.
  /// - Codes are normalized to uppercase; non-string / blank entries are
  ///   ignored.
  /// - An explicit empty array clears that store (no countries supported).
  ///
  /// Returns `true` if at least one store list was applied.
  static bool updateFromJson(Map<String, dynamic> json) {
    final Set<String>? appStore = _asCodeSet(json['appStore']);
    final Set<String>? playStore = _asCodeSet(json['playStore']);
    if (appStore == null && playStore == null) return false;
    setSupportedCountries(appStore: appStore, playStore: playStore);
    return true;
  }

  /// Fetches a raw JSON config string via [fetch] and applies it with
  /// [updateFromJson].
  ///
  /// Wire any backend: Firebase Remote Config, an HTTP endpoint, Supabase, etc.
  /// Returns `false` (leaving the current config untouched) if the fetch throws,
  /// returns null/empty, or the payload is not a JSON object. Never throws.
  static Future<bool> updateFromRemote(BillingConfigFetcher fetch) async {
    try {
      final String? raw = await fetch();
      if (raw == null || raw.trim().isEmpty) return false;
      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return updateFromJson(decoded);
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Extracts a normalized (uppercase, non-blank) set of codes from a dynamic
  /// JSON value, or `null` when the value is not a list.
  static Set<String>? _asCodeSet(dynamic value) {
    if (value is! List) return null;
    return value
        .whereType<String>()
        .map((String c) => c.trim().toUpperCase())
        .where((String c) => c.isNotEmpty)
        .toSet();
  }

  /// The configured supported countries for the current [store] (unmodifiable).
  static Set<String> supportedCountriesForCurrentStore() {
    switch (store) {
      case BillingStore.appStore:
        return Set<String>.unmodifiable(_appStoreCountries);
      case BillingStore.playStore:
        return Set<String>.unmodifiable(_playStoreCountries);
      case BillingStore.unknown:
        return const <String>{};
    }
  }

  /// `true` if [countryCode] (ISO 3166-1 alpha-2) is configured as supporting
  /// external / third-party payment for the current [store].
  static bool isExternalPaymentSupported(String countryCode) {
    final String cc = countryCode.toUpperCase();
    switch (store) {
      case BillingStore.appStore:
        return _appStoreCountries.contains(cc);
      case BillingStore.playStore:
        return _playStoreCountries.contains(cc);
      case BillingStore.unknown:
        return false;
    }
  }

  /// Resolves the current billing country and checks it against the configured
  /// supported list for the current store.
  ///
  /// Returns `false` when the country cannot be resolved.
  static Future<bool> isExternalPaymentSupportedHere() async {
    final String? cc = await getCountryCode();
    if (cc == null) return false;
    return isExternalPaymentSupported(cc);
  }
}
