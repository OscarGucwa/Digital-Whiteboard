//import 'dart:nativewrappers/_internal/vm/lib/internal_patch.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_digital_whiteboard/widgets/resend_email_button.dart';
import 'widgets/login_button.dart';
import 'widgets/sign_up_button.dart';
import 'create_account_page.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final user = FirebaseAuth.instance.currentUser;
  final actionCodeSettings = ActionCodeSettings(
    url: 'https://callisto-whiteboard.web.app/auth/action?mode=verifyEmail',
    handleCodeInApp: true, //app will process link with oobcode and mode
  );
  String? error;
  bool isLoggedIn = false;

  Future<void> _handleLogin() async{
    setState(() => error = null);
    final enteredEmail = _emailController.text.trim();
    final enteredPassword = _passwordController.text.trim();

    // You can print it to console (optional)
    debugPrint("Email: $enteredEmail | Password: $enteredPassword");

    if(user != null && !user!.emailVerified){
      //send non-null user a verification link
      await user!.sendEmailVerification(actionCodeSettings);
      await FirebaseAuth.instance.signOut(); //sign out until verified
      return;
    }

    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: enteredEmail, 
        password: enteredPassword,
      );
      debugPrint('YES - Signed in: uid=${cred.user?.uid}, verified=${cred.user?.emailVerified}');
      setState(() => isLoggedIn = true);
    } on FirebaseAuthException catch (e) {
      debugPrint('NO - FirebaseAuthException: code=${e.code}, message=${e.message}');
      setState(() => error = e.message);
    } catch (e){
      debugPrint('NO - Unknown error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 204, 243, 239),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Welcome to the Digital Whiteboard',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),

              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Enter your email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),

              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'Enter your password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  LoginButton(onPressed: _handleLogin),
                  const SizedBox(width: 10),
                  if (!isLoggedIn) 
                    SignUpButton(),
                  if(isLoggedIn)
                    ResendEmailButton(),
                ]
              )
            ],
          ),
        ),
      ),
    );
  }
}
