import 'package:firebase_auth/firebase_auth.dart';

final _auth = FirebaseAuth.instance;

Future<void> signUpAndVerify({
  required String email,
  required String password,
  required String confirmPassword,
}) async {
  //client-side email check. Does it resemble an email?
  final isEmail = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[A-Za-z]{2,}$').hasMatch(email);
  //wtf does this regexp mean?
  //raw string r'', meaning '\' is interpreted literally
  //START ^
  //  one or more (+) of [ 
  //    letters/digits/underscore (\w)
  //    period (\.) 
  //    hyphen (\-) 
  //  ]
  //  @
  //  one or more groups of (
  //    [one or more letters/digits/underscores/hyphens]
  //    followed by a period
  //  )
  //  top level domain (com, org, io, tv)
  //    two or more {2,} letters
  //END $
  if (!isEmail) throw Exception('Invalid email format');
  //do the entered passwords match?
  if (password != confirmPassword) throw Exception('Passwords do not match');

  final cred = await _auth.createUserWithEmailAndPassword(
    email: email, 
    password: password,
  );

  final actionCodeSettings = ActionCodeSettings(
    url: 'https://callisto-whiteboard.web.app/auth/action?mode=verifyEmail',
    handleCodeInApp: true, //app will process link with oobcode and mode
  );

  //send non-null user a verification link
  await cred.user!.sendEmailVerification(actionCodeSettings);

  await _auth.signOut(); //sign out until verified
}