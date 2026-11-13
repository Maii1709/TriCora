# TriCora Starter

TriCora is a Flutter application planned for Android and Web, with Firebase services and Google Maps.

## Important status
This is a **starter scaffold and development blueprint**, not a production-ready transportation system.
Firebase project credentials, Google Maps API keys, Firestore rules deployment, real authentication, GPS, notifications, ride workflows, and security testing still need to be configured and implemented.

## Prerequisites
- Flutter SDK (stable channel)
- Dart SDK (included with Flutter)
- Google Chrome
- Android Studio and Android SDK (for Android builds)
- Node.js and Firebase CLI (for Firebase Hosting)
- A Google account for Firebase and Google Maps Platform

Check your setup:
```bash
flutter doctor
flutter devices
```

## Create platform folders
From this project directory:
```bash
flutter create . --platforms=android,web
```

## Configure dependencies
```bash
flutter pub get
```

## Create Firebase project
1. Open https://console.firebase.google.com/
2. Create a project named `tricora` (or another available project ID).
3. Register Android and Web apps in the Firebase project.
4. Install Firebase CLI and FlutterFire CLI:
```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```
5. From this project directory, add Firebase packages:
```bash
flutter pub add firebase_core firebase_auth cloud_firestore
```
6. Configure the platforms:
```bash
flutterfire configure
```
Select the Firebase project and Android + Web platforms. This generates `lib/firebase_options.dart`.
7. Uncomment the Firebase initialization in `lib/main.dart` after the generated file exists.

## Configure Google Maps
1. Create or select a Google Cloud project.
2. Enable billing and the Maps JavaScript API (Web) and Maps SDK for Android.
3. Create separate restricted API keys for Web and Android.
4. Add the Web key to the Flutter Web map configuration and Android key to Android manifest configuration following Google's current official instructions.
5. Never commit unrestricted API keys or secrets to source control.

Google Maps setup reference:
https://developers.google.com/maps/flutter-package/config

## Run
```bash
flutter run -d chrome
```
For Android, start an emulator or connect a device:
```bash
flutter run
```

## Build
```bash
flutter build web --release
flutter build apk --release
```

## Suggested deployment
- Web: Firebase Hosting
- Android: signed APK/AAB distributed through an appropriate channel / Google Play after testing

## Project structure
- `lib/app`: app shell
- `lib/core`: shared theme and infrastructure
- `lib/features`: feature-first modules
- `docs`: architecture, database, security, and deployment notes

## Development rule
Do not use real passenger/driver personal information in development. Use synthetic test accounts until privacy controls and access rules are reviewed.
