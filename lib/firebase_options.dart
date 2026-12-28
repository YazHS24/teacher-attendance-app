import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase project and named Firestore Enterprise database configuration
/// for Android, iOS, and Web.
class DefaultFirebaseOptions {
  static const String firestoreDatabaseId = 'teacher-attendance-db';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCwLQMqiDt4Ub6NWJSK19K-Oe-UfHHzy00',
    appId: '1:768042027341:web:1e5fece3f526000e2d4f04',
    messagingSenderId: '768042027341',
    projectId: 'semiotic-archway-g3zd3',
    authDomain: 'semiotic-archway-g3zd3.firebaseapp.com',
    storageBucket: 'semiotic-archway-g3zd3.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCl5j-7pc-EOBe8tULksosYZ99aDAI9-Qk',
    appId: '1:768042027341:android:b19372798a983cf22d4f04',
    messagingSenderId: '768042027341',
    projectId: 'semiotic-archway-g3zd3',
    storageBucket: 'semiotic-archway-g3zd3.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyC0XixPC8bxPYw7YtppAz7Qq7OX5F50uHE',
    appId: '1:768042027341:ios:a25db05ff4b6312a2d4f04',
    messagingSenderId: '768042027341',
    projectId: 'semiotic-archway-g3zd3',
    storageBucket: 'semiotic-archway-g3zd3.firebasestorage.app',
    iosClientId:
        '768042027341-5fssbbtbu2h7vd0l950mmv8tbmsej20i.apps.googleusercontent.com',
    iosBundleId: 'com.school.teacherAttendance',
  );
}
