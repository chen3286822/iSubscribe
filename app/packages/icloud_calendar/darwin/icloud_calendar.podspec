Pod::Spec.new do |s|
  s.name             = 'icloud_calendar'
  s.version          = '0.0.1'
  s.summary          = 'Writes billing events into a dedicated iCloud calendar.'
  s.description      = <<-DESC
Writes billing events into a dedicated iCloud calendar and can delete that calendar.
                       DESC
  s.homepage         = 'https://github.com/chen3286822/iSubscribe'
  s.license          = { :type => 'AGPL-3.0' }
  s.author           = { 'iSubscribe' => 'dev@isubscribe.local' }
  s.source           = { :path => '.' }
  s.source_files = 'icloud_calendar/Sources/icloud_calendar/**/*.swift'
  s.ios.dependency 'Flutter'
  s.osx.dependency 'FlutterMacOS'
  s.ios.deployment_target = '15.0'
  s.osx.deployment_target = '12.0'
  s.frameworks = 'EventKit'
  s.ios.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.osx.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
