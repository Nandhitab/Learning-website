import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        // Fallback to web configuration for now, or you can throw an error
        // if you want to strictly enforce platform configurations.
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDKPHX7TAcrAxqgrAUo1u_8Zj2tyoXYhbY',
    appId: '1:164431393450:web:79493738847828f026d6d3',
    messagingSenderId: '164431393450',
    projectId: 'learning-app-cb45e',
    authDomain: 'learning-app-cb45e.firebaseapp.com',
    storageBucket: 'learning-app-cb45e.firebasestorage.app',
    measurementId: 'G-T3HTC5FMLZ',
  );
}
