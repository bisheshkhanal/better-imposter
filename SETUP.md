# BetterImposter - Setup & Deployment Guide

## Overview

**BetterImposter** is a free, offline word deduction party game built with Flutter. Think "Among Us" meets "Heads Up" - players get secret words, one person is the imposter who doesn't know the word, and everyone tries to figure out who it is.

### Tech Stack
- **Framework**: Flutter 3.24+ (Dart 3.5+)
- **State Management**: Riverpod (StateNotifier pattern)
- **Routing**: GoRouter

### Platform Support

This is a **cross-platform app** - one codebase runs everywhere:

| Platform | Folder | Status | Distribution |
|----------|--------|--------|--------------|
| Web | `web/` | ✅ Ready | Vercel, Firebase Hosting, etc. |
| Android | `android/` | ✅ Ready | Google Play Store |
| iOS | `ios/` | ✅ Ready | Apple App Store |
| Linux | `linux/` | ⚠️ Not configured | - |
| Windows | `windows/` | ⚠️ Not configured | - |
| macOS | `macos/` | ⚠️ Not configured | - |

---

## 1. Prerequisites

### Required Software (All Platforms)

| Tool | Version | How to Install |
|------|---------|----------------|
| Flutter SDK | 3.24+ | [flutter.dev/docs/get-started](https://docs.flutter.dev/get-started) |
| Git | Latest | [git-scm.com](https://git-scm.com/) |
| VS Code (recommended) | Latest | [code.visualstudio.com](https://code.visualstudio.com/) |
| Flutter VS Code Extension | Latest | Install from VS Code marketplace |

### Android Development (Required for Android builds)

| Tool | How to Install |
|------|----------------|
| Android Studio | [developer.android.com/studio](https://developer.android.com/studio) |
| Android SDK | Installed with Android Studio |
| Java/JDK 17+ | Usually bundled with Android Studio |

After installing Android Studio:
1. Open Android Studio → More Actions → SDK Manager
2. Install: Android SDK 34 (or latest)
3. Accept all licenses: `flutter doctor --android-licenses`

### iOS Development (Required for iOS builds - **macOS only**)

| Tool | How to Install |
|------|----------------|
| Xcode | Mac App Store (latest version) |
| CocoaPods | `sudo gem install cocoapods` |
| Apple Developer Account | [developer.apple.com](https://developer.apple.com) ($99/year) |

After installing Xcode:
```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
```

### Verify Installation
```bash
flutter doctor -v
```
You should see checkmarks for:
- ✅ Flutter SDK
- ✅ Android toolchain (for Android)
- ✅ Xcode (for iOS, macOS only)
- ✅ Chrome (for web)
- ✅ VS Code

---

## 2. Project Structure

```
better_imposter/
├── lib/
│   ├── main.dart                    # App entry point
│   ├── app.dart                     # Root widget (MaterialApp.router)
│   ├── core/
│   │   ├── router/
│   │   │   ├── app_router.dart      # GoRouter configuration
│   │   │   └── app_routes.dart      # Route path constants
│   │   ├── theme/
│   │   │   └── app_theme.dart       # ThemeData definition
│   │   └── widgets/
│   │       └── confirm_quit_scope.dart  # Back-button confirmation wrapper
│   └── features/
│       ├── categories/
│       │   ├── data/
│       │   │   └── categories_repository.dart  # Loads word JSON files
│       │   └── models/
│       │       ├── category.dart
│       │       └── word_entry.dart
│       ├── game/
│       │   ├── models/
│       │   │   ├── game_state.dart   # Immutable game state
│       │   │   └── player.dart
│       │   ├── presentation/
│       │   │   ├── reveal_screen.dart      # Per-player word reveal
│       │   │   ├── discussion_screen.dart  # Turn-taking + timer
│       │   │   └── round_end_screen.dart
│       │   └── providers/
│       │       └── game_provider.dart      # GameProvider (StateNotifier)
│       ├── setup/
│       │   ├── models/
│       │   │   └── game_config.dart
│       │   ├── presentation/
│       │   │   └── setup_screen.dart       # Player entry + category selection
│       │   └── providers/
│       │       └── setup_provider.dart
│       ├── settings/
│       │   └── presentation/
│       │       └── settings_screen.dart
│       └── how_to_play/
│           └── presentation/
│               └── how_to_play_screen.dart
├── assets/
│   └── words/                       # 25 JSON category files
│       ├── animals.json
│       ├── movies_tv.json
│       └── ... (23 more)
├── android/                         # Android native shell
├── ios/                             # iOS native shell
├── web/                             # Web assets
│   ├── index.html
│   ├── manifest.json                # PWA manifest
│   └── icons/
├── test/
│   ├── unit/                        # Unit tests
│   └── widget/                      # Widget tests
├── integration_test/
│   └── app_flow_test.dart           # E2E integration tests
├── test_driver/
│   └── integration_test.dart        # Integration test driver
├── pubspec.yaml                     # Dependencies
├── analysis_options.yaml            # Linter rules
├── vercel.json                      # Vercel deployment config
└── README.md
```

---

## 3. Local Development Setup

### Clone & Install Dependencies
```bash
git clone https://github.com/YOUR_USERNAME/better_imposter.git
cd better_imposter

# Install dependencies
flutter pub get
```

### Run the App

**Web (Chrome)** - fastest for development:
```bash
flutter run -d chrome
```

**Android (Emulator or Device)**:
```bash
# List available devices
flutter devices

# Run on specific device
flutter run -d <device_id>

# Or run on any Android device
flutter run -d android
```

**iOS (Simulator or Device - macOS only)**:
```bash
# Run on iOS Simulator
flutter run -d <simulator_id>

# Or run on any iOS device
flutter run -d ios
```

**Hot Reload**: Press `r` in terminal or use VS Code's hot reload button.

### Run Tests
```bash
# All tests
flutter test

# Specific test file
flutter test test/widget/setup_screen_test.dart

# Unit tests only
flutter test test/unit/

# Integration tests (requires chromedriver running on port 4444)
flutter drive --driver=test_driver/integration_test.dart \
              --target=integration_test/app_flow_test.dart \
              -d chrome
```

### Code Quality
```bash
# Static analysis
flutter analyze

# Should output: "No issues found!"
```

---

## 4. How the App Works

### Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                    BetterImposterApp                     │
│              (MaterialApp.router + AppTheme)             │
└─────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────┐
│                      GoRouter                            │
│    Routes: / → /reveal → /discussion → /round-end       │
│            /settings, /how-to-play                       │
└─────────────────────────────────────────────────────────┘
                            │
        ┌───────────────────┼───────────────────┐
        ▼                   ▼                   ▼
┌───────────────┐   ┌───────────────┐   ┌───────────────┐
│  SetupScreen  │   │ RevealScreen  │   │DiscussionScr │
│               │   │               │   │               │
│ SetupProvider │   │ GameProvider  │   │ GameProvider  │
│ (players,     │   │ (reveal phase)│   │ (timer, turns)│
│  categories,  │   │               │   │               │
│  options)     │   │               │   │               │
└───────────────┘   └───────────────┘   └───────────────┘
        │                   │                   │
        └───────────────────┴───────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────┐
│                   GameState (immutable)                  │
│  - players: List<Player>                                │
│  - secretWord: WordEntry                                │
│  - phase: GamePhase (reveal/discussion/ended)           │
│  - currentPlayerIndex, currentTurnIndex                  │
│  - remainingSeconds, isTimerPaused                       │
└─────────────────────────────────────────────────────────┘
```

### Game Flow

1. **Setup Screen** (`/`)
   - Enter 3-10 player names
   - Select word categories (or use custom words)
   - Configure options: imposter count, hints, timer
   - Tap "Start Game"

2. **Reveal Screen** (`/reveal`)
   - Hand device to each player
   - They tap to reveal their word (or "YOU ARE THE IMPOSTER")
   - Tap again to hide, then "Next Player"
   - After last player → auto-navigate to discussion

3. **Discussion Screen** (`/discussion`)
   - Shows current player's turn
   - Optional countdown timer
   - "Next Turn" button cycles through players
   - "Reveal Word" (with confirmation) shows the secret word

### State Management

The app uses **Riverpod** with `StateNotifierProvider.autoDispose`:

```dart
// GameProvider manages all game state
final gameProvider = StateNotifierProvider.autoDispose<
    GameProvider, GameState>((ref) {
  return GameProvider(CategoriesRepository());
});

// SetupProvider manages setup form state  
final setupProvider = StateNotifierProvider.autoDispose<
    SetupNotifier, SetupState>((ref) {
  return SetupNotifier();
});
```

Key providers:
- `gameProvider` - Game logic, state transitions, timer
- `setupProvider` - Form validation, player/category management

### Word Data

Words are stored as JSON in `assets/words/`:
```json
{
  "id": "animals",
  "displayName": "Animals",
  "icon": "🐾",
  "words": [
    {
      "word": "Elephant",
      "hints": ["Has a trunk", "Largest land mammal", "Gray skin"]
    }
  ]
}
```

---

## 5. Dependencies (pubspec.yaml)

```yaml
dependencies:
  flutter: sdk
  flutter_riverpod: ^2.6.1    # State management
  go_router: ^14.8.1          # Declarative routing
  url_launcher: ^6.3.0        # Open external URLs (settings)
  wakelock_plus: ^1.2.10      # Keep screen on during reveal

dev_dependencies:
  flutter_test: sdk
  integration_test: sdk
  flutter_lints: ^5.0.0       # Lint rules
  mocktail: ^0.3.0            # Mocking for tests
  fake_async: ^1.3.1          # Timer testing
```

---

## 6. Building for Production

### Web Build
```bash
# Build optimized web app
flutter build web --release

# Output: build/web/
```

### Android Build
```bash
# Build APK (for testing/distribution outside Play Store)
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk

# Build App Bundle (required for Google Play Store)
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab

# Build split APKs per ABI (smaller downloads)
flutter build apk --split-per-abi --release
# Output: 
#   build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk
#   build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
#   build/app/outputs/flutter-apk/app-x86_64-release.apk
```

### iOS Build (macOS only)
```bash
# Build for iOS (requires Xcode)
flutter build ios --release

# Output: build/ios/iphoneos/Runner.app

# For App Store, you'll need to archive via Xcode
# See section 9 for detailed steps
```

### Test Builds Locally

**Android APK:**
```bash
# Install on connected device
flutter install build/app/outputs/flutter-apk/app-release.apk
```

**iOS:**
```bash
# Open in Xcode for testing/sideloading
open ios/Runner.xcworkspace
```

---

## 7. Web Deployment (Vercel)

The project is configured for Vercel via `vercel.json`:

### Option A: Vercel CLI

```bash
# Install Vercel CLI
npm i -g vercel

# Login and deploy
vercel login
vercel
```

### Option B: Vercel Dashboard

1. Go to [vercel.com](https://vercel.com)
2. Click "Add New..." → "Project"
3. Import your GitHub repository
4. Click "Deploy"
5. Get URL: `https://better-imposter-xyz.vercel.app`

### Custom Domain
1. Vercel dashboard → Project → Settings → Domains
2. Add your domain
3. Update DNS records

---

## 8. Android Deployment (Google Play Store)

### 8.1 Create Google Play Developer Account

1. Go to [play.google.com/console](https://play.google.com/console)
2. Sign in with Google account
3. Pay one-time $25 registration fee
4. Complete account setup

### 8.2 Configure App Signing

**Option A: Let Google manage signing (Recommended)**

Google Play App Signing handles key management automatically.

**Option B: Self-manage signing key**

```bash
# Generate signing key
keytool -genkey -v -keystore better-imposter.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias better-imposter

# Create key.properties file in android/
cat > android/key.properties << 'EOF'
storePassword=<your-keystore-password>
keyPassword=<your-key-password>
keyAlias=better-imposter
storeFile=../better-imposter.jks
EOF
```

Update `android/app/build.gradle`:
```gradle
// Add before android { ... }
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    // ... existing config ...
    
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    
    buildTypes {
        release {
            signingConfig signingConfigs.release
        }
    }
}
```

### 8.3 Update App Metadata

**App Name & Package ID** (`android/app/build.gradle`):
```gradle
android {
    defaultConfig {
        applicationId "com.yourcompany.betterimposter"
        minSdkVersion 21
        targetSdkVersion 34
        versionCode 1
        versionName "1.0.0"
    }
}
```

**App Icon**:
Replace icons in `android/app/src/main/res/`:
- `mipmap-hdpi/ic_launcher.png` (72x72)
- `mipmap-mdpi/ic_launcher.png` (48x48)
- `mipmap-xhdpi/ic_launcher.png` (96x96)
- `mipmap-xxhdpi/ic_launcher.png` (144x144)
- `mipmap-xxxhdpi/ic_launcher.png` (192x192)

Or use a tool like [flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons).

### 8.4 Build Release AAB

```bash
# Clean previous builds
flutter clean

# Get dependencies
flutter pub get

# Build App Bundle (required for Play Store)
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### 8.5 Upload to Google Play Console

1. Go to [play.google.com/console](https://play.google.com/console)
2. Create new app → fill in details
3. Go to **Release** → **Production** → **Create new release**
4. Upload `app-release.aab`
5. Fill in release notes
6. Complete store listing:
   - App name, description, screenshots
   - Category: Games → Party
   - Content rating questionnaire
   - Privacy policy URL
7. Submit for review (typically 1-3 days)

### 8.6 Required Store Assets

| Asset | Size | Notes |
|-------|------|-------|
| App icon | 512x512 | High-res icon |
| Feature graphic | 1024x500 | Banner for store page |
| Phone screenshot | 16:9 ratio | At least 2, max 8 |
| Tablet screenshot | 16:9 ratio | Optional |

---

## 9. iOS Deployment (Apple App Store)

> ⚠️ **Requires macOS with Xcode and paid Apple Developer account ($99/year)**

### 9.1 Create Apple Developer Account

1. Go to [developer.apple.com](https://developer.apple.com)
2. Enroll in Apple Developer Program ($99/year)
3. Wait for verification (usually 24-48 hours)

### 9.2 Configure App in App Store Connect

1. Go to [appstoreconnect.apple.com](https://appstoreconnect.apple.com)
2. Click **My Apps** → **+** → **New App**
3. Fill in:
   - Name: BetterImposter
   - Primary Language: English
   - Bundle ID: `com.yourcompany.betterimposter`
   - SKU: `better-imposter-001`
4. Complete app information

### 9.3 Configure Signing in Xcode

```bash
# Open iOS project in Xcode
open ios/Runner.xcworkspace
```

In Xcode:
1. Select **Runner** project
2. Select **Runner** target
3. Go to **Signing & Capabilities**
4. Select your Team
5. Xcode will automatically manage signing

Or manual configuration in `ios/Runner.xcodeproj/project.pbxproj`:
```
PRODUCT_BUNDLE_IDENTIFIER = com.yourcompany.betterimposter;
DEVELOPMENT_TEAM = YOUR_TEAM_ID;
CODE_SIGN_IDENTITY = iPhone Distribution;
```

### 9.4 Update App Metadata

**App Icon** (`ios/Runner/Assets.xcassets/AppIcon.appiconset/`):
- Add all required sizes (20x20 to 1024x1024)
- Or use [flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons)

**Display Name & Version** (`ios/Runner/Info.plist`):
```xml
<key>CFBundleDisplayName</key>
<string>BetterImposter</string>
<key>CFBundleShortVersionString</key>
<string>1.0.0</string>
<key>CFBundleVersion</key>
<string>1</string>
```

### 9.5 Build and Archive

```bash
# Build for release
flutter build ios --release

# Open Xcode for archiving
open ios/Runner.xcworkspace
```

In Xcode:
1. Select **Any iOS Device (arm64)** as target
2. Menu: **Product** → **Archive**
3. Wait for archive to complete
4. **Organizer** window opens automatically

### 9.6 Upload to App Store Connect

In Xcode Organizer:
1. Select the archive
2. Click **Distribute App**
3. Select **App Store Connect**
4. Select **Upload**
5. Follow prompts (accept defaults)
6. Wait for upload and processing

### 9.7 Submit for Review

1. Go to [appstoreconnect.apple.com](https://appstoreconnect.apple.com)
2. Select your app
3. Wait for build to process (15-60 minutes)
4. Select build for review
5. Complete required information:
   - Screenshots (6.5" and 5.5" iPhone)
   - App description, keywords
   - Privacy policy URL
   - Age rating questionnaire
6. Click **Submit for Review**
7. Wait for review (typically 24-48 hours)

### 9.8 Required Store Assets

| Asset | Size | Notes |
|-------|------|-------|
| App icon | 1024x1024 | No alpha channel |
| iPhone 6.5" screenshots | 1284x2778 | At least 3 |
| iPhone 5.5" screenshots | 1242x2208 | At least 3 |
| iPad Pro screenshots | 2048x2732 | Optional |

---

## 10. Beta Testing (Firebase App Distribution)

Share your app with testers before public release.

### 10.1 Set Up Firebase

1. Go to [console.firebase.google.com](https://console.firebase.google.com)
2. Create new project: `better-imposter`
3. Add apps for each platform:
   - Android: Use package name `com.yourcompany.betterimposter`
   - iOS: Use bundle ID `com.yourcompany.betterimposter`
4. Download config files:
   - Android: `google-services.json` → `android/app/`
   - iOS: `GoogleService-Info.plist` → `ios/Runner/`

### 10.2 Add Firebase Dependencies

**Android** (`android/app/build.gradle`):
```gradle
dependencies {
    implementation platform('com.google.firebase:firebase-bom:32.0.0')
}
```

Apply plugin (`android/app/build.gradle`):
```gradle
apply plugin: 'com.google.gms.google-services'
```

**iOS** (`ios/Podfile`):
```ruby
target 'Runner' do
  pod 'Firebase/Analytics'
end
```

Then run:
```bash
cd ios && pod install
```

### 10.3 Install Firebase CLI

```bash
# Install via npm
npm install -g firebase-tools

# Login
firebase login

# Initialize in project
firebase init
# Select: App Distribution
```

### 10.4 Upload Builds for Testing

**Android:**
```bash
# Build APK
flutter build apk --release

# Upload to Firebase
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
  --app YOUR_FIREBASE_APP_ID \
  --groups testers
```

**iOS:**
```bash
# Build and export IPA (via Xcode)
# Then upload:
firebase appdistribution:distribute build/Runner.ipa \
  --app YOUR_FIREBASE_APP_ID \
  --groups testers
```

### 10.5 Add Testers

1. Firebase Console → App Distribution
2. Add testers by email
3. They receive download link
4. Testers install via TestFlight (iOS) or direct APK (Android)

---

## 11. GitHub Repository Setup

### Initialize Git
```bash
cd better_imposter

git init
git add .
git commit -m "Initial commit: BetterImposter game"
```

### Create GitHub Repo
1. Go to [github.com/new](https://github.com/new)
2. Repository name: `better-imposter`
3. Description: "A free, offline word deduction party game"
4. Public or Private
5. Click "Create repository"

### Push to GitHub
```bash
git remote add origin https://github.com/YOUR_USERNAME/better-imposter.git
git branch -M main
git push -u origin main
```

---

## 12. Clean Up Unused Platforms

If you only plan to support Web, Android, and iOS:

```bash
# Remove unused platform folders
rm -rf linux/ windows/ macos/
```

This reduces repo size and CI/CD complexity.

> **Note**: Add these folders to `.gitignore` as well if you want to prevent them from being tracked in the future.

---

## 13. CI/CD with GitHub Actions (Optional)

Automate builds on every push.

Create `.github/workflows/build.yml`:

```yaml
name: Build and Deploy

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  build-web:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.24.0'
      - run: flutter pub get
      - run: flutter test
      - run: flutter build web --release
      - uses: peaceiris/actions-gh-pages@v3
        if: github.ref == 'refs/heads/main'
        with:
          github_token: ${{ secrets.GITHUB_TOKEN }}
          publish_dir: ./build/web

  build-android:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.24.0'
      - uses: actions/setup-java@v3
        with:
          java-version: '17'
          distribution: 'temurin'
      - run: flutter pub get
      - run: flutter build apk --release
      - uses: actions/upload-artifact@v3
        with:
          name: android-apk
          path: build/app/outputs/flutter-apk/app-release.apk
```

---

## 14. Troubleshooting

### Flutter Doctor Issues
```bash
# Re-run with verbose
flutter doctor -v

# Accept Android licenses
flutter doctor --android-licenses
```

### Build Errors
```bash
# Clean everything
flutter clean
flutter pub get

# For iOS issues
cd ios && pod install && cd ..
```

### Android Signing Issues
```bash
# Verify keystore
keytool -list -v -keystore better-imposter.jks

# Debug build works but release doesn't?
# Check key.properties path in build.gradle
```

### iOS Signing Issues
```bash
# Refresh certificates
flutter build ios --release --no-codesign

# Then archive in Xcode
open ios/Runner.xcworkspace
```

### Test Failures
```bash
# Run with verbose output
flutter test test/path/to/test.dart --reporter expanded
```

---

## 15. Quick Reference Commands

| Task | Command |
|------|---------|
| Run dev (web) | `flutter run -d chrome` |
| Run dev (Android) | `flutter run -d android` |
| Run dev (iOS) | `flutter run -d ios` |
| All tests | `flutter test` |
| Static analysis | `flutter analyze` |
| Build web | `flutter build web --release` |
| Build Android APK | `flutter build apk --release` |
| Build Android AAB | `flutter build appbundle --release` |
| Build iOS | `flutter build ios --release` |
| Clean project | `flutter clean` |
| List devices | `flutter devices` |
| Upgrade Flutter | `flutter upgrade` |

---

## Summary

| Platform | Build Command | Output | Distribution |
|----------|---------------|--------|--------------|
| Web | `flutter build web --release` | `build/web/` | Vercel, Firebase Hosting |
| Android | `flutter build appbundle --release` | `app-release.aab` | Google Play Store |
| iOS | `flutter build ios --release` | `Runner.app` | App Store (via Xcode) |

### Recommended Deployment Order

1. **Web** → Deploy to Vercel (fastest, no approval needed)
2. **Android** → Google Play (1-3 day review)
3. **iOS** → App Store (1-2 day review, requires Mac)

### Before First Release Checklist

- [ ] Update app icon and splash screen
- [ ] Add privacy policy URL
- [ ] Prepare store screenshots (6-8 per platform)
- [ ] Write compelling app description
- [ ] Test on physical devices
- [ ] Set up Firebase for beta testing
- [ ] Configure app signing (Android/iOS)

The app is fully functional offline, works as a PWA, and requires no backend!
