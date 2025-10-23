import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_digital_whiteboard/email_verification.dart';
import 'package:flutter_digital_whiteboard/login_screen.dart';
import 'my_home_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      //streambuilder listens for changes to auth state
      //(function returns [User] object or null)
      //runs builder any time a change occurs
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // When waiting for data:
        if (snapshot.connectionState == ConnectionState.waiting) {
          return CircularProgressIndicator();
        }

        //snapshot data is User object (or null)
        final user = snapshot.data; 

        debugPrint(
          'AuthGate → state=${snapshot.connectionState}, '
          'uid=${user?.uid}, anon=${user?.isAnonymous}, '
          'email=${user?.email}'
        );

        //stay on page if user is null
        if (user == null) return const LoginScreen(); 
        
        //need to complete email verification
        if (!user.emailVerified) { 
          return const LoginScreen();
        }

        // User signed in and verified
        return const MyHomePage();
      },
    );
  }
}
