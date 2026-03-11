# Flutter Vision Claw

A Flutter application that integrates with **Meta Ray-Ban smart glasses** using Meta's Wearables Device Access Toolkit (DAT). Stream live POV video from the glasses to your iPhone and capture photos to share directly from the app.

---

## Features

- **Glasses pairing** — Register Meta Ray-Ban glasses via the Meta AI app with a single tap
- **Live video stream** — Zero-copy 720×1280 video streamed to a Flutter `Texture` widget at 30 or 60 fps
- **Photo capture** — Snap stills from the live feed and share them via the native share sheet
- **Quality selector** — Toggle stream quality on the fly
- **Connection management** — Disconnect button with haptic feedback
- **Deep link callback** — Handles the `fluttervisionclaw://` URL scheme returned by Meta AI after pairing

---

## Requirements

| Platform | Minimum version |
|----------|----------------|
| iOS      | 17.0            |
| Android  | API 24 (Android 7.0) |

Additional requirements:
- **Meta AI app** installed on the same device
- **Meta Ray-Ban glasses** registered in your Meta account
- **Developer Mode** enabled in Meta AI → Settings → Device → Developer

---

## Setup

### 1. Clone the `flutter_meta_wearables_dat` plugin

This app depends on the local plugin at `../flutter_meta_wearables_dat` (sibling directory). Clone or copy it alongside this project:

```
Documents/New project/
├── flutter_vision_claw/    ← this repo
└── flutter_meta_wearables_dat/   ← sibling plugin
```

### 2. iOS — add the MWDATCore.xcframework

The Meta binary framework is not distributed via pub.dev. Copy `MWDATCore.xcframework` (provided separately by Meta) into:

```
flutter_meta_wearables_dat/ios/Frameworks/MWDATCore.xcframework
```

Then run:

```bash
cd flutter_vision_claw
flutter pub get
cd ios && pod install
```

### 3. Android — GitHub Packages token

The Android native SDK is hosted on GitHub Packages. Add your token to `android/local.properties` (never commit this file):

```properties
github_token=ghp_YOUR_TOKEN_HERE
```

Or export it as an environment variable:

```bash
export GITHUB_TOKEN=ghp_YOUR_TOKEN_HERE
```

### 4. Meta Developer credentials

The app is preconfigured with the credentials registered at the Meta Wearables Developer Center:

- **App ID:** `901613836077214`
- **URL scheme:** `fluttervisionclaw://`

These are set in `ios/Runner/Info.plist` (MWDAT dict) and `android/app/src/main/AndroidManifest.xml`.

If you register your own app at the Meta Wearables Developer Center, update both files with your own AppID and ClientToken.

---

## Running

```bash
flutter pub get
flutter run          # connected device or simulator
flutter run --release
```

---

## Architecture

```
lib/
├── main.dart                   # App entry, deep link routing, provider setup
├── providers/
│   ├── device_provider.dart    # Registration state, camera permission, disconnect
│   └── stream_provider.dart    # Active stream session, photo capture
└── screens/
    ├── home_screen.dart        # Pairing UI, debug diagnostics
    └── stream_screen.dart      # Live video feed, FPS/quality controls
```

### State management

The app uses the `provider` package with two `ChangeNotifier`s:

- **`DeviceProvider`** — wraps `MetaWearablesDat` API: registration state stream, `startRegistration()`, `disconnect()`, `handleUrl()`, camera permission helpers
- **`StreamSessionProvider`** — wraps the active device stream: start/stop, FPS, quality, photo capture

### Deep link flow

1. User taps **Connect My Glasses** → `MetaWearablesDat.startRegistration()` opens Meta AI
2. User approves in the Meta AI dialog
3. Meta AI redirects to `fluttervisionclaw://...`
4. `AppDelegate.application(_:open:options:)` fires and forwards the URL to Flutter via the `flutter_vision_claw/deep_link` method channel
5. `DeviceProvider.handleUrl()` calls `MetaWearablesDat.handleUrl()` and refreshes registration state
6. UI switches from `HomeScreen` to `StreamScreen`

As a fallback, `app_links` listens to the URL stream and a 2-second polling timer checks registration state for 2 minutes after registration is initiated.

---

## Platform-specific notes

### iOS

- Deployment target: **iOS 17.0** (required by `MWDATCore.xcframework`)
- Background modes: `bluetooth-peripheral`, `external-accessory`
- External accessory protocol: `com.meta.ar.wearable`
- The `AppDelegate` overrides `application(_:open:options:)` to forward deep links to Flutter via a native method channel — this is more reliable than relying solely on `app_links` on iOS 17+

### Android

- Uses `FlutterFragmentActivity` (required for camera permission bottom sheet)
- `minSdk` set to 24
- Native SDK pulled from GitHub Packages maven repository
- Bluetooth and camera permissions declared in `AndroidManifest.xml`

---

## Dependencies

| Package | Purpose |
|---------|---------|
| `flutter_meta_wearables_dat` | Meta Wearables DAT bridge (local path) |
| `provider` | State management |
| `app_links` | Deep link URI stream |
| `share_plus` | Native share sheet for captured photos |
| `url_launcher` | URL scheme diagnostics / debug |

---

## Roadmap

### Glasses interaction
- [ ] **Audio capture** — stream microphone input from the glasses alongside video
- [ ] **Wink-to-capture gesture** — detect the glasses' built-in wink gesture to trigger photo capture hands-free
- [ ] **Touch pad controls** — map the Ray-Ban frame touch gestures (tap, swipe) to in-app actions
- [ ] **Battery & connection status** — display real-time battery level and signal strength in the stream UI
- [ ] **Video recording** — record stream segments to the device camera roll with start/stop controls
- [ ] **Zoom & pan** — pinch-to-zoom overlay on the stream texture

### Seamless UX
- [ ] **Auto-reconnect** — automatically re-pair glasses when the app is foregrounded if the connection was lost
- [ ] **Onboarding flow** — guided first-launch walkthrough (install Meta AI → enable Developer Mode → pair)
- [ ] **Background stream** — keep the video stream alive when the app moves to background (picture-in-picture)
- [ ] **Haptic feedback layer** — richer haptic patterns for connection events, captures, and AI responses
- [ ] **Offline mode** — queue actions and sync when back online

### Gemini AI integration
- [ ] **Live scene understanding** — pipe each video frame to Gemini Vision API for real-time object/scene description
- [ ] **"What am I looking at?"** — on-demand voice query that sends the current frame to Gemini and reads the answer aloud via TTS
- [ ] **Contextual overlays** — render Gemini-generated labels and bounding boxes on top of the stream texture
- [ ] **Conversation memory** — maintain a rolling context window so follow-up questions reference earlier frames
- [ ] **Multimodal search** — combine audio (from glasses mic) + video frame as a single Gemini prompt

### OpenClaw personal assistant
- [ ] **Always-on assistant** — integrate OpenClaw agent loop: glasses camera feeds perception, Gemini/Claude handles reasoning, TTS speaks results
- [ ] **Task execution** — let the assistant take actions (set reminders, send messages, search the web) triggered by voice or gesture
- [ ] **Knowledge base** — attach a personal vector store so the assistant can answer questions about the user's own notes and documents
- [ ] **Custom wake word** — activate the assistant hands-free with a configurable wake phrase
- [ ] **Agent tool use** — expose glasses camera + microphone as tools the OpenClaw agent can invoke autonomously

### Workspace integration
- [ ] **Google Workspace** — share captured photos/videos directly to Drive, attach frames to Docs/Slides, and trigger Meet recording from the glasses
- [ ] **Notion** — one-tap "add to Notion" action to append a photo + AI caption to a selected page
- [ ] **Slack / Teams** — send clips or AI-summarised moments to a workspace channel without leaving the app
- [ ] **Calendar awareness** — detect when the user is in a meeting (via calendar API) and offer meeting-specific actions (take notes, transcribe discussion)
- [ ] **Linear / Jira** — create a bug or task with an attached screenshot directly from the stream screen
