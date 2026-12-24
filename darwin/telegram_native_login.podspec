#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint telegram_native_login.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'telegram_native_login'
  s.version          = '0.1.0'
  s.summary          = 'Log in with Telegram from Flutter apps.'
  s.description      = <<-DESC
The iOS and macOS implementation of the telegram_native_login Flutter plugin.
                       DESC
  s.homepage         = 'https://pub.dev/packages/telegram_native_login'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = 'The telegram_native_login authors'
  s.source           = { :path => '.' }
  s.source_files     = 'telegram_native_login/Sources/telegram_native_login/**/*.swift'
  s.resource_bundles = {
    'telegram_native_login_privacy' => ['telegram_native_login/Sources/telegram_native_login/PrivacyInfo.xcprivacy']
  }

  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'
  s.ios.deployment_target = '15.0'
  s.osx.deployment_target = '12.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
