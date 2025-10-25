//The example file we used is published here:
//https://pub.dev/packages/flutter_drawing_board/example by fluttercandies.com

//Our project uses the example as a foundation/starting point

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

//Firebase setup
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_digital_whiteboard/connect_to_emulators.dart';
import 'package:flutter_digital_whiteboard/my_home_page.dart';
import 'firebase_options.dart';

import 'auth_gate.dart';
import 'auth_action_page.dart';
import 'Landing_Page.dart';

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

  //connect to emulators if locally hosting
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

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Collaborative Whiteboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadePageTransitionsBuilder(),
            TargetPlatform.iOS: FadePageTransitionsBuilder(),
            TargetPlatform.macOS: FadePageTransitionsBuilder(),
            TargetPlatform.windows: FadePageTransitionsBuilder(),
            TargetPlatform.linux: FadePageTransitionsBuilder(),
            TargetPlatform.fuchsia: FadePageTransitionsBuilder(),
          },
        ),
      ),
      home: const LandingPage(),

      routes: {
        '/login': (_) => const AuthGate(),
        '/Whiteboard': (_) => const MyHomePage(),
      },
    );
  }
}

class FadePageTransitionsBuilder extends PageTransitionsBuilder {
  const FadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(opacity: animation, child: child);
  }
}
