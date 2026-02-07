# Firebase Setup (Android + iOS)

## Android Placeholder Checklist
1. Add Android app in Firebase Console (package name example: `com.example.ipon_tracker`).
2. Download `google-services.json`.
3. Place file at:
   - `android/app/google-services.json`
4. In `android/build.gradle`:
   - Add Google services classpath.
5. In `android/app/build.gradle`:
   - Apply `com.google.gms.google-services` plugin.

## iOS Placeholder Checklist
1. Add iOS app in Firebase Console (bundle id example: `com.example.iponTracker`).
2. Download `GoogleService-Info.plist`.
3. Place file at:
   - `ios/Runner/GoogleService-Info.plist`
4. Open `ios/Runner.xcworkspace` in Xcode and confirm plist is in target.
5. Run:
   - `cd ios && pod install`

## Auth + Firestore Setup
1. Firebase Console -> Authentication -> Sign-in method -> enable `Email/Password`.
2. Firestore Database -> create in production mode.
3. Deploy rules and indexes:
   - `firebase deploy --only firestore:rules,firestore:indexes`

## FlutterFire CLI
Run in project root:
```bash
flutterfire configure
```
This updates `lib/firebase_options.dart` with real project keys.
