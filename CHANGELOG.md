## 1.1.0

* Android: upgrade the bundled Google Play Billing Library from `7.1.1` to
  `9.1.0`. Google Play rejects updates for apps on a Billing Library older than
  `8.0.0` starting Aug 31, 2026 — apps that depend on this plugin only through
  its `7.1.1` were flagged by that check.
* Android: the billing library version is now overridable from the consuming
  app via the `billingCountryBillingVersion` Gradle property, so pinning no
  longer requires forking the plugin.
* No Dart or platform-channel API changes; `getBillingConfigAsync()` and the
  SIM / locale fallback behave exactly as before.

## 1.0.1

* Refine pub.dev topics: drop platform-name tags (`ios`, `android`) in favor of
  `payments` and `monetization`.
* Metadata-only release; no API or behavior changes.

## 1.0.0

* Initial stable release.
* Cross-platform billing storefront country:
  * iOS — App Store storefront via StoreKit (`Storefront.current` /
    `SKPaymentQueue.storefront`).
  * Android — Google Play billing country via
    `BillingClient.getBillingConfigAsync()`, with SIM / device-locale fallback.
* Country codes normalized to ISO 3166-1 alpha-2 on both platforms.
* Configurable per-store third-party payment gating:
  `setSupportedCountries`, `isExternalPaymentSupported`,
  `isExternalPaymentSupportedHere`.
* Transport-agnostic remote config (no added dependency): `updateFromJson`,
  `updateFromRemote`, plus `appStoreSupportedCountries` /
  `playStoreSupportedCountries` getters.
