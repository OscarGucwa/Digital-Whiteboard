import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

final _auth = FirebaseAuth.instance;

Future<void> signUpAndVerify({
  required String email,
  required String password,
}) async {
  //client-side email check. Does it resemble an email?
  final isEmail = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[A-Za-z]{2,}$').hasMatch(email);
  if (!isEmail) throw Exception('Invalid email format');

  final cred = await _auth.createUserWithEmailAndPassword(
    email: email, 
    password: password,
  );

  final actionCodeSettings = ActionCodeSettings(
    url: 'https://callisto-whiteboard.web.app/auth/action?mode=verifyEmail',
    handleCodeInApp: true, //won't redirect
  );

  await cred.user!.sendEmailVerification(actionCodeSettings);

  await _auth.signOut(); //sign out until verified
}