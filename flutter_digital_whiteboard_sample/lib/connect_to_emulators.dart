import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


/// Connects to firebase emulators.
/// 
/// Does nothing when not locally hosted.
Future<void> connectToEmulators() async {
  if (kDebugMode) {
    const host = 'localhost';
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
      sslEnabled: false,
    );
    debugPrint('Connected to emulators');
  } else {
    debugPrint('Connected to production');
  }
}