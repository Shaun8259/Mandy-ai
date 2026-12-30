# MANDY AI

**A mobile companion that makes it easy to start a conversation, switch to voice, and pick up where you left off.**

MANDY combines a custom Flutter interface with Firebase account data and an authenticated Cloudflare Worker that calls NVIDIA Nemotron. I built the project to explore what it takes to turn an AI chat prototype into a signed mobile release across iOS and Android.

<p align="center"><img src="assets/brand/mandy_app_icon_source.png" alt="MANDY AI app icon" width="160"></p>

## What I built

| Feature | How it works |
| --- | --- |
| Conversations | Suggested questions start a chat. A recent-chats drawer lets users switch threads or start a new one. Firebase Realtime Database stores messages and conversation preferences for each signed-in account. |
| Voice mode | The app requests microphone access when the user starts listening, and requests speech recognition on iOS. Native speech recognition transcribes the input, and the device can read MANDY's answer aloud. |
| Profiles and memories | Firebase Authentication supports email/password and Google sign-in. Firestore stores editable profiles and saved memories. Database rules scope reads and writes to each user's ID. |
| Personalization | Four themes update the interface immediately and persist locally after the app closes. The conversation interface supports English, Tamil, and Tanglish. |
| Mobile releases | The Android build produces a signed APK and App Bundle. An Xcode release scheme installs a standalone iPhone build that opens from the Home Screen. |

## How the pieces fit

```mermaid
flowchart LR
  A["Flutter app<br/>iOS and Android"] --> B["Firebase Authentication"]
  A --> C["Firestore<br/>Profiles and memories"]
  A --> D["Realtime Database<br/>Chats and preferences"]
  A -->|"HTTPS + Firebase ID token"| E["Cloudflare Worker"]
  E -->|"Server-side API key"| F["NVIDIA Nemotron"]
```

- **One mobile codebase, native device behavior.** Flutter handles navigation, animation, and theming. Platform permissions and operating-system speech services handle voice.
- **The model API key stays server-side.** The Worker validates Firebase ID tokens and forwards requests to NVIDIA. The app sends recent conversation context and relevant saved memories to generate replies.
- **Shared reference data and user memory are separate.** Users control the memories stored under their own accounts. A deployment can configure shared reference content independently. The repository includes a demo persona.

## Build locally

You’ll need Flutter, the Android SDK for Android, and Xcode with the iOS toolchain on macOS for iPhone development. Use your own Firebase project and relay when running a separate deployment.

1. Enable email/password and Google sign-in in Firebase Authentication. Create Firestore and a Realtime Database, then deploy the included rules to that project.
2. Register the Android and iOS apps in Firebase. Add your platform configuration files at `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`. Set the correct bundle IDs, Android signing fingerprint, and iOS Google sign-in URL scheme for your project.
3. Copy `lib/firebase_options.dart.example` to `lib/firebase_options.dart`. Fill in your Firebase app values, Realtime Database URL, and Google OAuth client IDs.
4. Configure the [Cloudflare relay](cloudflare/README.md) with your Firebase project ID and an NVIDIA API key. Point Flutter at your relay:

   ```sh
   flutter pub get
   flutter run --dart-define=MANDY_API_URL=https://your-relay.example
   ```

The [FastAPI backend](backend/README.md) is available as a local development alternative. Use the **MANDY Device Release** scheme in `ios/Runner.xcworkspace` for standalone iPhone installs.

## Portfolio downloads

The [v1.1.0 release](https://github.com/Shaun8259/Mandy-ai/releases/tag/v1.1.0) includes a signed Android preview and an unsigned iOS package. The preview uses simulated replies and local themes. Configure Firebase and a relay for the full connected experience. The iOS package is unsigned. It needs Apple signing and provisioning before it can be installed on an iPhone.

## Verification

These checks describe the underlying app implementation. The GitHub downloads run in portfolio preview mode.

- Flutter tests cover permission branching, recognition callbacks, handing replies to the speech engine, and restoring the saved theme.
- Build 4 launched as a signed release on a physical iPhone 16 Pro running iOS 18.6. Launch checks also reached sign-in on the iPhone 18 Pro and Pro Max simulators.
- The Android release APK passed signature verification, and the App Bundle passed bundle validation. The packages target Android 7 and later. The iOS release targets iOS 15 and later.
- Store distribution and remaining physical-device checks are tracked in the [release checklist](docs/release-checklist.md).

```sh
cp -n lib/firebase_options.dart.example lib/firebase_options.dart
flutter pub get
flutter test
```

To run the offline preview from source, use `flutter run -t lib/portfolio_main.dart`.
