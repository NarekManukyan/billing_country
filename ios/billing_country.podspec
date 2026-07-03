#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint billing_country.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'billing_country'
  s.version          = '0.0.1'
  s.summary          = 'Get the App Store billing storefront country code.'
  s.description      = <<-DESC
Cross-platform Flutter plugin to get the App Store / Google Play billing
country and gate third-party payments. iOS side reads the StoreKit storefront.
                       DESC
  s.homepage         = 'https://github.com/NarekManukyan/billing_country'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Narek Manukyan' => 'narek.manukyan.2031@gmail.com' }
  s.source           = { :path => '.' }
  s.source_files = 'billing_country/Sources/billing_country/**/*'
  s.dependency 'Flutter'
  s.platform = :ios, '13.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'billing_country_privacy' => ['billing_country/Sources/billing_country/PrivacyInfo.xcprivacy']}
end
