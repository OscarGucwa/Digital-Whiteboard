//The example file we used is published here:
//https://pub.dev/packages/flutter_drawing_board/example by fluttercandies.com

//Our project uses the example as a foundation/starting point

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

//Firebase setup
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_digital_whiteboard/connect_to_emulators.dart';
import 'firebase_options.dart';

import 'my_home_page.dart';
import  'login_screen.dart';
import 'auth_gate.dart';

/// Application entry point.
/// 
/// - Ensures Flutter bindings are initialized before doing async work.
/// - Initializes Firebase with platform-specific options from `firebase_options.dart`.
/// - Configures global error handling via [FlutterError.onError]:
///   - Dumps error details to the console.
///   - Exits the app if in release mode.
/// - Finally, launches the root widget [MyApp] using [runApp].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase before running app
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await connectToEmulators();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
    if (kReleaseMode) {
      exit(1);
    }
  };

/// Root widget of the application.
/// 
/// - Extends [StatelessWidget] since it has no mutable state.
/// - Wraps the app in a [MaterialApp] with:
///   - Title: "Drawing Test".
///   - Theme: A basic blue primary swatch.
///   - Home: The [MyHomePage] widget, which contains the whiteboard logic.
  runApp(const MyApp());
}

// void main() {
//   FlutterError.onError = (FlutterErrorDetails details) {
//     FlutterError.dumpErrorToConsole(details);
//     if (kReleaseMode) {
//       exit(1);
//     }
//   };

//   runApp(const MyApp());
// }

//void main() {
//  FlutterError.onError = (FlutterErrorDetails details) {
//    FlutterError.dumpErrorToConsole(details);
//    if (kReleaseMode) {
//      exit(1);
//    }
//  };
//
//  runApp(const MyApp());
//}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drawing Test',
      theme: ThemeData(primarySwatch: Colors.blue),

      //home: const LoginScreen(),
      home: const AuthGate(),

      // routes: {
      //   '/home': (context) => const MyHomePage(),
      // },
    );
  }
}