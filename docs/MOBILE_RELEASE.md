# Mobile release guide

App id `app.betterimposter` on both stores. Store rules below were checked on 2026-12-22.

## Status

| Item | State |
|------|-------|
| App id, name, icons, splash | Done |
| Privacy policy and terms pages | Done, live at `/privacy` and `/terms` |
| Export compliance flag (iOS) | Done, `ITSAppUsesNonExemptEncryption` is false |
| Target API 36 (Play requirement) | Done, inherited from Flutter |
| iOS 13+ target, UIScene lifecycle | Done, release build compiles without signing |
| Android Gradle toolchain | Done, release bundle compiles and launches on an API 36 emulator |
| Full rounds on an Android emulator and iPhone simulator | Done with `integration_test/`, and by hand on Android |
| Run on a real iPhone and Android phone | To do |
| Play upload key | Done, `~/better-imposter-upload.jks`; back it up |
| Apple signing team | To do |
| Developer accounts | To do |
| Play graphics and listing text | Done, in `store/play/` |
| App Store screenshots | To do |

## 1. Tools on the Mac

1. Install Xcode 26.6 (Apple silicon) from [Apple's downloads page](https://developer.apple.com/download/all/?q=Xcode%2026.6). The App Store only offers Xcode 27, which needs macOS 26.6 or later and a newer Flutter (see below). Then:
   ```bash
   xcodes install 26.6 --path ~/Downloads/Xcode_26.6_Apple_silicon.xip --select
   sudo xcodebuild -runFirstLaunch
   xcodebuild -downloadPlatform iOS
   brew install cocoapods
   ```
2. Install the Android tools. Android Studio is optional.
   ```bash
   brew install openjdk@17
   brew install --cask android-commandlinetools
   export JAVA_HOME=/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home
   sdkmanager --sdk_root="$HOME/Library/Android/sdk" "cmdline-tools;19.0" platform-tools \
     "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358" "cmake;3.22.1"
   flutter config --android-sdk "$HOME/Library/Android/sdk" --jdk-dir "$JAVA_HOME"
   flutter doctor --android-licenses
   ```
   Keep `cmdline-tools` at 19.0 inside the SDK folder. Flutter 3.41 cannot read the licence status from version 24.
3. `flutter doctor` should show no errors.

If the repo sits in a folder that iCloud syncs (Desktop or Documents), iOS builds fail with a misleading "Development Team" error. The real cause is "resource fork, Finder information, or similar detritus not allowed". Keep iCloud out of the build folder, and repeat this after every `flutter clean`:

```bash
rm -rf build/ios && mkdir -p build && xattr -w 'com.apple.fileprovider.ignore#P' 1 build
```

Moving the repo out of the synced folder fixes it for good.

If you install Xcode 27, upgrade Flutter first (3.47 or later is the version Flutter documents for it). That raises the iOS minimum to 15 and wants newer Gradle, AGP and Kotlin versions, so do it as its own change. Update `FLUTTER_VERSION` in `.github/workflows/ci.yml` to match.

## 2. Test on real phones

```bash
flutter run --release -d <device>
```

Check these by hand, since widget tests cannot:

- The app launches past the splash screen.
- The screen stays on through reveal, discussion and voting.
- Lock the phone for 30 seconds during a timed discussion. The timer should have moved on by 30 seconds.
- The phone buzzes when the timer reaches zero.
- The quit button works on reveal, discussion and voting.
- The keyboard does not cover the "Last chance" guess field.
- Player names are still there after force-closing the app.
- Settings links open the browser.

## 3. Google Play

1. Create a Play Console account ($25 once). **Personal accounts created after 13 November 2023 must run a closed test with at least 12 testers opted in for 14 days in a row before they can publish.** Recruit testers early, and get a few more than 12. Organisation accounts are exempt.
2. Create the upload key. Keep the file and passwords backed up outside the repo.
   ```bash
   /opt/homebrew/opt/openjdk@17/bin/keytool -genkey -v -keystore ~/better-imposter-upload.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. Create `android/key.properties` (gitignored):
   ```properties
   storeFile=/Users/you/better-imposter-upload.jks
   storePassword=...
   keyAlias=upload
   keyPassword=...
   ```
   Without this file the build silently uses debug keys, and Play rejects it.
4. `flutter build appbundle --release`, then upload `build/app/outputs/bundle/release/app-release.aab` to a closed testing track. Accept Play App Signing.
5. Fill in the listing, content rating, target audience and data safety. For data safety: no data collected, no data shared. Names and custom words stay on the device.

Graphics: icon 512x512 PNG, feature graphic 1024x500 with no alpha, and 2 to 8 phone screenshots. The long side can be at most 2.3 times the short side.

## 4. App Store

1. Join the Apple Developer Program ($99 a year).
2. Open `ios/Runner.xcworkspace`, select the Runner target, then Signing & Capabilities, and pick your team. Commit the `DEVELOPMENT_TEAM` change.
3. In App Store Connect, create the app with bundle id `app.betterimposter`. This is also where you find out whether the name "Better Imposter" is free.
4. `flutter build ipa --release`, then upload `build/ios/ipa/*.ipa` with the Transporter app.
5. Test through TestFlight, then submit.
6. App privacy: "Data Not Collected". Answer the current age rating questionnaire.

Screenshots: iPhone 6.9-inch (1260x2736, 1290x2796 or 1320x2868) and iPad 13-inch (2064x2752 or 2048x2732), 1 to 10 each, no alpha. The iPad set is required because the app supports iPad. To skip it, set `TARGETED_DEVICE_FAMILY = "1"` before the first release. Apple does not let you drop iPad support later.

## 5. Decisions before submitting

- **Branded categories.** Harry Potter, One Piece, Superheroes and Brands & Logos use other companies' names. Using them as trivia words is common, but reviewers can object. Keep them out of the title, keywords and screenshots, and be ready to rename the two franchise categories.
- **Support contact.** The only contact is GitHub Issues. Both stores also ask for a contact email, and Play shows it publicly.

## 6. Every later release

Raise `version` in `pubspec.yaml`. The number after `+` must increase on every upload to either store.

## Sources

- [Apple upcoming requirements](https://developer.apple.com/news/upcoming-requirements/)
- [Apple screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications)
- [Play testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465)
- [Play target API level](https://support.google.com/googleplay/android-developer/answer/11926878)
- [Play graphics](https://support.google.com/googleplay/android-developer/answer/9866151)
- [Flutter UIScene migration](https://docs.flutter.dev/release/breaking-changes/uiscene-lifecycle-ios)
- [Flutter 3.47 release notes](https://flutter.dev/blog/whats-new-in-flutter-3-47)
