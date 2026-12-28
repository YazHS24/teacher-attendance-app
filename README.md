# Teacher Attendance Register (Android, iOS & Web)

Cross-platform Flutter application for school administrators and principals to register, monitor, and export yearly teacher attendance with real-time cloud sync and Google Sign-In.

## Features

- **Daily Faculty Roll-Call**: Mark `Present (P)`, `Late (L)`, `Half Day (HD)`, `On Duty (OD)`, `Casual Leave (CL)`, `Medical Leave (ML)`, `Earned Leave (EL)`, and `Absent (A)` with check-in/out timestamps, remarks, and one-tap **Mark All Unmarked Present**.
- **Yearly Summary & 12-Month Matrix**: School-wide monthly trend chart, per-teacher yearly attendance percentage (`1.0` for `P`/`L`/`OD`, `0.5` for `HD`), CL/ML/EL annual leave quota tracking, and an interactive sticky-column monthly matrix register.
- **Individual Teacher Yearly Ledger**: Full 12-month calendar heatmap for each faculty member plus exception/leave logs.
- **Academic Year & Holiday Management**: Supports Apr–Mar, Jan–Dec, Aug–Jul, or custom academic dates, configurable working weekdays, annual CL/ML/EL quotas, and public/school/vacation holiday exclusions.
- **CSV Reports**: Export Yearly Teacher Summaries and Monthly Registers via native Android/iOS share sheet (with clipboard fallback).

## Project Configuration

- **Google Cloud / Firebase Project**: `semiotic-archway-g3zd3` (`asia-east1`)
- **Firestore Enterprise Database**: `teacher-attendance-db`
- **Firebase Config Files**:
  - `firebase-applet-config.json` (Web SDK config & database ID)
  - `lib/firebase_options.dart` (Android, iOS, and Web `FirebaseOptions`)
  - `android/app/google-services.json` (Android `com.school.teacher_attendance`)
  - `ios/Runner/GoogleService-Info.plist` (iOS `com.school.teacherAttendance`)
  - `firestore.rules` (released to `cloud.firestore/teacher-attendance-db`)

## Running Locally

```bash
# Run static analysis and tests
flutter analyze
flutter test

# Build / Run on Android
flutter build apk --debug
flutter run -d android

# Build / Run on iOS (requires macOS + Xcode + CocoaPods)
cd ios && pod install && cd ..
flutter run -d ios
```
