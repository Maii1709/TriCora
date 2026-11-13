# Setup and Deployment Checklist

## Local environment
- [ ] Install Flutter stable
- [ ] Install Android Studio and Android SDK
- [ ] Install Google Chrome
- [ ] Run `flutter doctor`
- [ ] Run `flutter devices`

## Generate native/web platform files
```bash
flutter create . --platforms=android,web
```

## Firebase
- [ ] Create Firebase project
- [ ] Register Android app using a permanent unique application ID
- [ ] Register Web app
- [ ] Enable Authentication providers
- [ ] Create Cloud Firestore database in an appropriate region
- [ ] Install Firebase CLI
- [ ] Install FlutterFire CLI
- [ ] Run `flutterfire configure`
- [ ] Add Firebase initialization in `main.dart`
- [ ] Write and deploy Firestore Security Rules
- [ ] Configure backups and monitoring

## Google Maps
- [ ] Enable billing
- [ ] Enable Maps SDK for Android
- [ ] Enable Maps JavaScript API
- [ ] Create separate restricted Android and Web API keys
- [ ] Add keys using platform-specific configuration
- [ ] Restrict Android key by package name and signing certificate
- [ ] Restrict Web key by allowed referrers
- [ ] Configure usage quotas and billing alerts

## Test
```bash
flutter analyze
flutter test
flutter run -d chrome
```

## Production builds
```bash
flutter build web --release
flutter build apk --release
```

For Play Store distribution, create a signed Android App Bundle (`.aab`) and complete store listing, privacy, and policy requirements.

## Web hosting
Firebase Hosting is the proposed deployment target:
```bash
npm install -g firebase-tools
firebase login
firebase init hosting
```
Choose Flutter Web if offered by the CLI, configure the project, then deploy:
```bash
firebase deploy
```

Do not deploy until authentication, database rules, privacy controls, and critical workflows have passed tests.
