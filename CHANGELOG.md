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
