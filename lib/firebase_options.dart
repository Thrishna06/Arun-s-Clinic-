// File generated for Dr. Arun's Clinic Firebase integration.
// ignore_for_file: type=lint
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
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // Web Firebase configuration
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDemoClinicKeyWeb1234567890abcdef',
    appId: '1:100000000000:web:dr_arun_clinic_web',
    messagingSenderId: '100000000000',
    projectId: 'dr-arun-clinic',
    authDomain: 'dr-arun-clinic.firebaseapp.com',
    storageBucket: 'dr-arun-clinic.appspot.com',
  );

  // Android Firebase configuration
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDemoClinicKeyAndroid1234567890abcdef',
    appId: '1:100000000000:android:dr_arun_clinic_android',
    messagingSenderId: '100000000000',
    projectId: 'dr-arun-clinic',
    storageBucket: 'dr-arun-clinic.appspot.com',
  );

  // iOS Firebase configuration
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDemoClinicKeyIOS1234567890abcdef',
    appId: '1:100000000000:ios:dr_arun_clinic_ios',
    messagingSenderId: '100000000000',
    projectId: 'dr-arun-clinic',
    storageBucket: 'dr-arun-clinic.appspot.com',
    iosBundleId: 'com.clinic.drArunClinic',
  );

  // macOS Firebase configuration
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyDemoClinicKeyIOS1234567890abcdef',
    appId: '1:100000000000:ios:dr_arun_clinic_ios',
    messagingSenderId: '100000000000',
    projectId: 'dr-arun-clinic',
    storageBucket: 'dr-arun-clinic.appspot.com',
    iosBundleId: 'com.clinic.drArunClinic',
  );

  // Windows Firebase configuration
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDemoClinicKeyWeb1234567890abcdef',
    appId: '1:100000000000:web:dr_arun_clinic_web',
    messagingSenderId: '100000000000',
    projectId: 'dr-arun-clinic',
    authDomain: 'dr-arun-clinic.firebaseapp.com',
    storageBucket: 'dr-arun-clinic.appspot.com',
  );
}
