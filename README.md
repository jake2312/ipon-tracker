# Ipon Tracker (Flutter + Firebase)

Ipon Tracker is an advanced savings and budget tracker with:
- Daily savings goals (multi-goal)
- Single-day and bulk deposits with deterministic auto-distribution
- Full month calendar with completion states
- Streak tracking and monthly completion rate
- Analytics charts (line, bar, pie)
- Firebase Auth + Firestore user-isolated data

## Tech Stack
- Flutter (latest stable recommended)
- Firebase Core, Auth, Firestore
- Riverpod (state management)
- go_router (routing)
- table_calendar (calendar UI)
- fl_chart (analytics)

## Project Structure
```text
lib/
  app.dart
  main.dart
  firebase_options.dart
  core/
    router/app_router.dart
    utils/date_utils.dart
    utils/sample_seed_generator.dart
  domain/
    entities/
    repositories/
    services/
    usecases/
  data/
    datasources/
    models/
    repositories/
  presentation/
    providers/
    controllers/
    screens/
      auth/
      goals/
      dashboard/
      calendar/
      deposits/
      transactions/
      analytics/
      settings/
    widgets/
test/
  domain/services/
firestore.rules
firestore.indexes.json
```

## Firestore Data Model
- `users/{uid}`
- `users/{uid}/goals/{goalId}`
- `users/{uid}/transactions/{txId}`
- `users/{uid}/daily_allocations/{allocationId}`
- `users/{uid}/daily_summaries/{summaryId}`
- `users/{uid}/contributors/{contributorId}`

### Key fields
- `goals`: `name`, `dailyGoalAmount`, `startDate`, `endDate`, `active`, `createdAt`
- `transactions`: `goalId`, `type`, `amount`, `date`, `distributionStartDate`, `effectiveDate`, `contributor`, `note`, `createdAt`, `unallocatedAmount`
- `daily_allocations`: `goalId`, `txId`, `date`, `dateKey`, `amount`, `contributor`, `note`, `createdAt`
- `daily_summaries`: `goalId`, `date`, `dateKey`, `totalSaved`, `dailyGoalAmount`, `completed`, `updatedAt`

## Setup

### 1) Install prerequisites
- Flutter SDK
- Firebase CLI: `npm i -g firebase-tools`
- FlutterFire CLI: `dart pub global activate flutterfire_cli`

### 2) Get dependencies
```bash
flutter pub get
```

### 3) Generate platform folders (if missing)
If `android/` and `ios/` are missing in your local copy:
```bash
flutter create .
```

### 4) Configure Firebase project
1. Create a Firebase project in Firebase Console.
2. Enable Email/Password in Authentication.
3. Create Firestore in production mode.
4. Run:
```bash
flutterfire configure
```
This will generate real values for `lib/firebase_options.dart`.

### 5) Android setup
1. Register Android app in Firebase Console.
2. Download `google-services.json`.
3. Put it in `android/app/google-services.json`.
4. Ensure Google services Gradle plugin is enabled.

### 6) iOS setup
1. Register iOS app in Firebase Console.
2. Download `GoogleService-Info.plist`.
3. Put it in `ios/Runner/GoogleService-Info.plist`.
4. Run `cd ios && pod install` after `flutter pub get`.

### 7) Deploy rules + indexes
```bash
firebase login
firebase use <your-project-id>
firebase deploy --only firestore:rules,firestore:indexes
```

### 8) Run
```bash
flutter run
```

## Bulk Distribution Logic (Implemented)
- Starts at `distributionStartDate` (or today)
- Fills incomplete days first (where `saved < dailyGoalAmount`)
- Creates one allocation per affected day tied to `txId`
- Stores unallocated remainder when goal `endDate` is reached
- Deterministic + idempotent because allocations are persisted
- Edit/delete transaction:
  - removes prior allocations by `txId`
  - recalculates `daily_summaries`
  - re-distributes for updated bulk transactions

## Tests
Run:
```bash
flutter test
```

Covered:
- `BulkAllocator` distribution behavior and end-date remainder
- `StreakCalculator` current/longest streak and monthly completion rate

## Optional Seed Data
Use `SampleSeedGenerator` in `lib/core/utils/sample_seed_generator.dart` from a debug flow after login to create sample goal + transactions.
