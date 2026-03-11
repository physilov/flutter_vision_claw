# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
flutter pub get          # Install dependencies
flutter run              # Run on connected device
flutter analyze          # Lint / static analysis
dart format lib/         # Format source code
cd ios && pod install    # Re-install iOS pods (after pubspec changes)
```

## Architecture

Flutter app that bridges to Meta's Wearables Device Access Toolkit (DAT) for streaming live POV video from Meta Ray-Ban glasses.

**Key dependency:** `flutter_meta_wearables_dat` at path `../flutter_meta_wearables_dat` (local plugin sibling). The iOS binary `MWDATCore.xcframework` must be present inside that plugin — it is not on pub.dev.

**State management:** `provider` package with two `ChangeNotifier`s:
- `DeviceProvider` — wraps all `MetaWearablesDat` API calls: registration state stream subscription, `startRegistration()`, `disconnect()`, `handleUrl()`, camera permission
- `StreamSessionProvider` — manages active `DeviceStream`: start/stop, FPS (30/60), quality, photo capture

**Screens:**
- `HomeScreen` — shown when `!isRegistered`; "Connect My Glasses" button, debug error/state display, `fb-viewapp://` test button
- `StreamScreen` — shown when `isRegistered`; full-screen `Texture` widget (720×1280), FPS/quality chips, photo capture + share

**Deep link flow:** Meta AI redirects to `fluttervisionclaw://...` after user approves in-app.
- Primary path: `AppDelegate.application(_:open:options:)` → native method channel `flutter_vision_claw/deep_link` → `_onNativeDeepLink` in `main.dart`
- Fallback 1: `app_links` URI stream
- Fallback 2: 2-second polling timer (`startRegistrationPolling`) for 2 minutes after `startRegistration()` returns

## Platform requirements

- iOS deployment target: **17.0** (required by MWDATCore.xcframework, compiled with iOS 26 SDK)
- Android `minSdk`: 24; uses `FlutterFragmentActivity` (camera permission sheet)
- Android native SDK from GitHub Packages — requires `github_token` in `android/local.properties` (gitignored)

## Meta credentials (Info.plist + AndroidManifest)

- AppID: `901613836077214`
- URL scheme: `fluttervisionclaw://`
- ClientToken: stored in `ios/Runner/Info.plist` under `MWDAT.ClientToken`
