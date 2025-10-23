//import 'dart:html' as html;

import 'package:firebase_auth/firebase_auth.dart';

Future<String> completeEmailVerification() async {
  final uri = Uri.base;
  final mode = uri.queryParameters['mode'];
  final oobCode = uri.queryParameters['oobCode'];

  if (mode == 'verifyEmail' && oobCode != null) {
    await FirebaseAuth.instance.applyActionCode(oobCode);
    await FirebaseAuth.instance.currentUser?.reload();
    return 'Email verified';
  }
  return 'Nothing to verify';
}