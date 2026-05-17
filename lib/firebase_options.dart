// File generated manually from Firebase MCP server SDK config.
// Project: gymflow-mgmt-app  |  Package: com.gymflow.app

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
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
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux – '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCr_CIoyXcYMMu7DyF6ecLSptyUZKvkbBI',
    appId: '1:693294575691:android:8d20d8e2d06fa271abddce',
    messagingSenderId: '693294575691',
    projectId: 'gymflow-mgmt-app',
    storageBucket: 'gymflow-mgmt-app.firebasestorage.app',
  );

  // iOS & other platforms – add configs here when you register them in Firebase.
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCr_CIoyXcYMMu7DyF6ecLSptyUZKvkbBI',
    appId: '1:693294575691:android:0c22fa9503418040abddce',
    messagingSenderId: '693294575691',
    projectId: 'gymflow-mgmt-app',
    storageBucket: 'gymflow-mgmt-app.firebasestorage.app',
    iosBundleId: 'com.gymflow.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCr_CIoyXcYMMu7DyF6ecLSptyUZKvkbBI',
    appId: '1:693294575691:android:0c22fa9503418040abddce',
    messagingSenderId: '693294575691',
    projectId: 'gymflow-mgmt-app',
    storageBucket: 'gymflow-mgmt-app.firebasestorage.app',
    iosBundleId: 'com.gymflow.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCr_CIoyXcYMMu7DyF6ecLSptyUZKvkbBI',
    appId: '1:693294575691:android:0c22fa9503418040abddce',
    messagingSenderId: '693294575691',
    projectId: 'gymflow-mgmt-app',
    storageBucket: 'gymflow-mgmt-app.firebasestorage.app',
    authDomain: 'gymflow-mgmt-app.firebaseapp.com',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCr_CIoyXcYMMu7DyF6ecLSptyUZKvkbBI',
    appId: '1:693294575691:android:0c22fa9503418040abddce',
    messagingSenderId: '693294575691',
    projectId: 'gymflow-mgmt-app',
    storageBucket: 'gymflow-mgmt-app.firebasestorage.app',
    authDomain: 'gymflow-mgmt-app.firebaseapp.com',
  );
}
