import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
//import 'package:flutter_digital_whiteboard/email_verification.dart';
import 'package:flutter_digital_whiteboard/login_screen.dart';
import 'my_home_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate>{

  User? user;
  bool loading = true;
  

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  ///refreshes user's token so firestore rules will let them read and write
  Future<void> _checkAuth() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    await currentUser?.reload();
    await currentUser?.getIdToken(true);
    setState(() {
      user = FirebaseAuth.instance.currentUser;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      //streambuilder listens for changes to auth state
      //(function returns [User] object or null)
      //runs builder any time a change occurs
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // still loading auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        //snapshot data is User object (or null)
        final user = snapshot.data;

        debugPrint(
          'AuthGate → state=${snapshot.connectionState}, '
          'uid=${user?.uid}, anon=${user?.isAnonymous}, '
          'email=${user?.email}'
        );

        //stay on page if user is null or not verified
        if (user == null || !user!.emailVerified) {
          debugPrint("MyHomePage blocked");
          return const LoginScreen();
        } 

        // User signed in
        return const MyHomePage();
      },
    );
  }
}
