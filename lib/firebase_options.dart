// lib/firebase_options.dart
//
//   PLACEHOLDER — replace this file with the output of:
//     flutterfire configure
//
// Steps:
//   1. Install: dart pub global activate flutterfire_cli
//   2. Run: flutterfire configure --project=YOUR_FIREBASE_PROJECT_ID
//   3. This file will be auto-generated with your credentials.
//
// DO NOT commit real credentials to version control.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBc2g4W1sjiN40HijNncRAXYuYT5v2WWzg',
    appId: '1:136064418126:android:2f85f15d1a9c59ea321e1f',
    messagingSenderId: '136064418126',
    projectId: 'to-do-d27e9',
    storageBucket: 'to-do-d27e9.firebasestorage.app',
  );

  //   Replace the placeholder values below with your real Firebase config.

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCoTXq5GY1VGOVHfrJJwPoYY5e7OV8V-Ec',
    appId: '1:136064418126:ios:ffe7b1cb123e86f2321e1f',
    messagingSenderId: '136064418126',
    projectId: 'to-do-d27e9',
    storageBucket: 'to-do-d27e9.firebasestorage.app',
    iosBundleId: 'com.app.todo',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_WEB_API_KEY',
    appId: 'YOUR_WEB_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );
}