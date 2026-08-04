// lib/firebase_options.dart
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
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBWl0LXO-g9wQTTrV-13ngfzyHWcQf0hms',
    appId: '1:638437831640:web:3e9ef7c40793a898ceb8ad',
    messagingSenderId: '638437831640',
    projectId: 'emergency-kh',
    authDomain: 'emergency-kh.firebaseapp.com',
    storageBucket: 'emergency-kh.firebasestorage.app',
    measurementId: 'G-6LR58RDQBB',
  );

  // For Android, you'll need to add an Android app in Firebase Console
  // and replace these values
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBWl0LXO-g9wQTTrV-13ngfzyHWcQf0hms', // Same as web for now
    appId: '1:638437831640:android:YOUR_ANDROID_APP_ID', // Replace after adding Android app
    messagingSenderId: '638437831640',
    projectId: 'emergency-kh',
    storageBucket: 'emergency-kh.firebasestorage.app',
  );

  // For iOS, you'll need to add an iOS app in Firebase Console
  // and replace these values
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBWl0LXO-g9wQTTrV-13ngfzyHWcQf0hms', // Same as web for now
    appId: '1:638437831640:ios:YOUR_IOS_APP_ID', // Replace after adding iOS app
    messagingSenderId: '638437831640',
    projectId: 'emergency-kh',
    storageBucket: 'emergency-kh.firebasestorage.app',
    iosClientId: 'YOUR_IOS_CLIENT_ID', // Replace after adding iOS app
    iosBundleId: 'com.yourcompany.emergency', // Replace with your bundle ID
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBWl0LXO-g9wQTTrV-13ngfzyHWcQf0hms',
    appId: '1:638437831640:ios:YOUR_MACOS_APP_ID', // Replace after adding macOS app
    messagingSenderId: '638437831640',
    projectId: 'emergency-kh',
    storageBucket: 'emergency-kh.firebasestorage.app',
    iosClientId: 'YOUR_MACOS_CLIENT_ID', // Replace after adding macOS app
    iosBundleId: 'com.yourcompany.emergency', // Replace with your bundle ID
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBWl0LXO-g9wQTTrV-13ngfzyHWcQf0hms',
    appId: '1:638437831640:web:3e9ef7c40793a898ceb8ad', // Using web app ID for Windows
    messagingSenderId: '638437831640',
    projectId: 'emergency-kh',
    authDomain: 'emergency-kh.firebaseapp.com',
    storageBucket: 'emergency-kh.firebasestorage.app',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyBWl0LXO-g9wQTTrV-13ngfzyHWcQf0hms',
    appId: '1:638437831640:web:3e9ef7c40793a898ceb8ad', // Using web app ID for Linux
    messagingSenderId: '638437831640',
    projectId: 'emergency-kh',
    authDomain: 'emergency-kh.firebaseapp.com',
    storageBucket: 'emergency-kh.firebasestorage.app',
  );
}