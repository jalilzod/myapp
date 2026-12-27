// Run after `flutter create .` and after every Hanora update:  dart run tool/setup.dart
// Prepares the Android and iOS folders. Running it twice changes nothing.
import 'dart:io';

String addOnce(String s, String marker, String Function(String) change) => s.contains(marker) ? s : change(s);

void main() {
  _manifest();
  _gradle();
  _signing();
  _plist();
  _iphoneOnly();
}

/// The first release is for iPhone. Without this Apple also asks for iPad pictures.
void _iphoneOnly() {
  final f = File('ios/Runner.xcodeproj/project.pbxproj');
  if (!f.existsSync()) return;
  f.writeAsStringSync(f.readAsStringSync().replaceAll('TARGETED_DEVICE_FAMILY = "1,2";', 'TARGETED_DEVICE_FAMILY = 1;'));
  stdout.writeln('The app is set to iPhone only.');
}

void _manifest() {
  final f = File('android/app/src/main/AndroidManifest.xml');
  if (!f.existsSync()) {
    stderr.writeln('Run "flutter create . --org com.hanora --platforms android,ios" first.');
    exit(1);
  }
  var s = f.readAsStringSync();
  for (final p in ['INTERNET', 'RECEIVE_BOOT_COMPLETED', 'RECORD_AUDIO']) {
    s = addOnce(s, 'android.permission.$p',
        (s) => s.replaceFirst('<application', '<uses-permission android:name="android.permission.$p"/>\n    <application'));
  }
  s = addOnce(s, 'android.hardware.microphone', (s) => s.replaceFirst('<application',
      '<uses-feature android:name="android.hardware.microphone" android:required="false"/>\n    <application'));
  s = addOnce(s, 'android.intent.action.TTS_SERVICE', (s) {
    const intent = '<intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>';
    return s.contains('<queries>')
        ? s.replaceFirst('<queries>', '<queries>\n        $intent')
        : s.replaceFirst('</manifest>', '    <queries>$intent</queries>\n</manifest>');
  });
  s = addOnce(s, 'ScheduledNotificationReceiver', (s) => s.replaceFirst('</application>', """
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    </application>"""));
  // The way back from the Google login page to the app.
  s = addOnce(s, 'login-callback', (s) => s.replaceFirst('</activity>', """
            <meta-data android:name="flutter_deeplinking_enabled" android:value="false"/>
            <intent-filter>
                <action android:name="android.intent.action.VIEW"/>
                <category android:name="android.intent.category.DEFAULT"/>
                <category android:name="android.intent.category.BROWSABLE"/>
                <data android:scheme="com.hanora.app" android:host="login-callback"/>
            </intent-filter>
        </activity>"""));
  s = s.replaceFirst('android:label="hanora"', 'android:label="Hanora"');
  f.writeAsStringSync(s);
  stdout.writeln('AndroidManifest.xml is ready.');
}

/// The reminder package needs "desugaring" switched on.
void _gradle() {
  final kts = File('android/app/build.gradle.kts'), groovy = File('android/app/build.gradle');
  final isKts = kts.existsSync();
  final f = isKts ? kts : groovy;
  if (!f.existsSync()) return;
  var s = f.readAsStringSync();
  if (!s.contains('compileOptions {')) {
    stderr.writeln('No compileOptions in ${f.path}. Please send this file to Claude.');
    exit(1);
  }
  s = addOnce(s, 'oreLibraryDesugaringEnabled', (s) => s.replaceFirst(
      'compileOptions {',
      isKts
          ? 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true'
          : 'compileOptions {\n        coreLibraryDesugaringEnabled true'));
  s = addOnce(s, 'desugar_jdk_libs', (s) => isKts
      ? '${s.trimRight()}\n\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
      : "${s.trimRight()}\n\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n");
  f.writeAsStringSync(s);
  stdout.writeln('${f.path} is ready.');
}

/// Signs the release with your upload key when android/key.properties exists.
void _signing() {
  final kts = File('android/app/build.gradle.kts'), groovy = File('android/app/build.gradle');
  final isKts = kts.existsSync();
  final f = isKts ? kts : groovy;
  if (!f.existsSync()) return;
  var s = f.readAsStringSync();
  if (s.contains('hanoraKeys')) return;
  final debugLine = RegExp(isKts
      ? r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)'
      : r'signingConfig\s*=?\s*signingConfigs\.debug');
  final types = RegExp(r'\n(\s*)buildTypes\s*\{').firstMatch(s);
  if (!debugLine.hasMatch(s) || types == null) {
    stderr.writeln('Release signing could not be added to ${f.path}. Please send this file to Claude.');
    exit(1);
  }
  final start = RegExp(r'\nandroid\s*\{').firstMatch(s)!;
  if (isKts) {
    // Changed from the end of the file to the start, so the positions stay right.
    s = s.replaceFirst(debugLine, 'signingConfig = signingConfigs.getByName(if (hanoraKeys.isEmpty()) "debug" else "release")');
    s = s.replaceRange(types.start, types.start, """

    signingConfigs {
        if (!hanoraKeys.isEmpty()) create("release") {
            storeFile = file(hanoraKeys.getProperty("storeFile"))
            storePassword = hanoraKeys.getProperty("storePassword")
            keyAlias = hanoraKeys.getProperty("keyAlias")
            keyPassword = hanoraKeys.getProperty("keyPassword")
        }
    }
""");
    s = s.replaceRange(start.start, start.start, """

val hanoraKeys = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.reader().use { load(it) }
}
""");
  } else {
    s = s.replaceFirst(debugLine, 'signingConfig = hanoraKeys.isEmpty() ? signingConfigs.debug : signingConfigs.release');
    s = s.replaceRange(types.start, types.start, """

    signingConfigs {
        if (!hanoraKeys.isEmpty()) release {
            storeFile file(hanoraKeys['storeFile'])
            storePassword hanoraKeys['storePassword']
            keyAlias hanoraKeys['keyAlias']
            keyPassword hanoraKeys['keyPassword']
        }
    }
""");
    s = s.replaceRange(start.start, start.start, """

def hanoraKeys = new Properties()
def hanoraKeyFile = rootProject.file('key.properties')
if (hanoraKeyFile.exists()) hanoraKeyFile.withReader { hanoraKeys.load(it) }
""");
  }
  if (isKts && !s.contains('import java.util.Properties')) s = 'import java.util.Properties\n\n$s';
  f.writeAsStringSync(s);
  stdout.writeln('Release signing is ready.');
}

void _plist() {
  final f = File('ios/Runner/Info.plist');
  if (!f.existsSync()) return;
  var s = f.readAsStringSync();
  String put(String s, String xml) => s.replaceFirst('<dict>', '<dict>\n$xml');
  s = addOnce(s, 'ITSAppUsesNonExemptEncryption', (s) => put(s, '\t<key>ITSAppUsesNonExemptEncryption</key>\n\t<false/>'));
  s = addOnce(s, 'NSMicrophoneUsageDescription', (s) => put(s,
      '\t<key>NSMicrophoneUsageDescription</key>\n\t<string>Hanora listens while you say a word in Tone Check and shows your tones. Your voice stays on this phone.</string>'));
  s = addOnce(s, 'CFBundleLocalizations', (s) => put(s,
      '\t<key>CFBundleLocalizations</key>\n\t<array>\n\t\t<string>en</string>\n\t\t<string>ru</string>\n\t\t<string>tg</string>\n\t</array>'));
  s = addOnce(s, 'FlutterDeepLinkingEnabled', (s) => put(s, '\t<key>FlutterDeepLinkingEnabled</key>\n\t<false/>'));
  s = addOnce(s, 'com.hanora.app', (s) => put(s,
      '\t<key>CFBundleURLTypes</key>\n\t<array>\n\t\t<dict>\n\t\t\t<key>CFBundleTypeRole</key>\n\t\t\t<string>Editor</string>\n'
      '\t\t\t<key>CFBundleURLSchemes</key>\n\t\t\t<array>\n\t\t\t\t<string>com.hanora.app</string>\n\t\t\t</array>\n\t\t</dict>\n\t</array>'));
  s = s.replaceFirstMapped(
      RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*'), (m) => '${m[1]}Hanora');
  f.writeAsStringSync(s);
  stdout.writeln('Info.plist is ready.');
}
