# MANDY AI release checklist

Version 1.1.0. Build 4 is the latest signed release. Checks below that refer to earlier builds are labeled.

## Build and account

- [x] Verify the build 4 APK signature and validate its Android App Bundle.
- [x] Launch the build 3 Android APK on the emulator.
- [ ] Run build 4 on a physical Android phone.
- [x] Build the signed iOS release and confirm build 4 launches on a physical iPhone 16 Pro running iOS 18.6.
- [x] Register a test account with the Android Firebase configuration and sign in with the iOS configuration.
- [ ] Verify Google sign-in and sign-out in both release apps.
- [ ] Verify password reset and account deletion in the apps with a disposable account.
- [x] Verify that build 4 reaches sign-in on iOS 18.6 and on iPhone 18 Pro and Pro Max simulators running iOS 27.2.
- [ ] Verify the release on physical devices running iOS 26 and newer.

## Chat, profile, and memory

- [x] Deploy the HTTPS relay and receive an authenticated Nemotron reply through both platform configurations.
- [x] Confirm text chat on a physical Android phone. Confirmed during build 3 testing.
- [ ] Confirm a text reply in the iPhone app.
- [x] Write and read a test profile and private memory in Firestore.
- [x] Write and read chat history and preferences and retrieve chats ordered by recent activity.
- [x] Verify both databases reject unsigned reads. Remove the temporary account and its records.
- [ ] Edit a profile, reopen a recent chat, and confirm **New chat** starts an empty thread in both release apps.

## Voice and appearance

- [x] Verify the shipped Android package declares microphone access and the iOS package includes microphone and speech recognition descriptions.
- [x] Run automated Android and iOS permission checks. These cover denied access, the required permission requests, recognition callbacks, and handing reply text to the speech engine.
- [x] Test selecting different themes, keeping the theme when returning to the previous screen, and reloading the saved preference.
- [ ] Android phone: with microphone access unset, tap the mic and see the OS prompt. Allow access, speak a short message, and hear MANDY reply.
- [ ] iPhone: with microphone and speech access unset, tap the mic and see both prompts. Allow access, speak a short message, and hear MANDY reply.
- [ ] On each phone, deny access and verify the Settings shortcut. Then grant it and confirm voice works.
- [ ] On each phone, apply a theme, fully close the app, reopen it, and confirm the same theme is active.

## Before wider distribution

- [ ] Check weak or offline connections, large text, and a clean install versus an upgrade.
- [ ] If distributing through an app store, finish the store listing, privacy disclosures, support information, and distribution signing.
