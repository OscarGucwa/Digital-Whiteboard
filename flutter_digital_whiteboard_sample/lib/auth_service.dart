import 'package:firebase_auth/firebase_auth.dart';

class OAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Google Sign-In (Web Popup Flow)
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Create the Google provider
      GoogleAuthProvider googleProvider = GoogleAuthProvider();
      googleProvider.addScope('email');
      googleProvider.setCustomParameters({'prompt': 'select_account'});

      // Trigger the popup
      return await _auth.signInWithPopup(googleProvider);
    } catch (e) {
      print("Error signing in with Google: $e");
      return null;
    }
  }

  // Microsoft Sign-In (Web Popup Flow)
  Future<UserCredential?> signInWithMicrosoft() async {
    try {
      // Create the Microsoft provider
      OAuthProvider microsoftProvider = OAuthProvider('microsoft.com');
      
      // 'prompt: select_account' forces the user to choose an account, 
      // useful if they have multiple Microsoft accounts.
      microsoftProvider.setCustomParameters({
        'prompt': 'select_account', 
        'tenant': 'common', // Use 'common' for both Personal and Work accounts
      });

      // Trigger the popup
      return await _auth.signInWithPopup(microsoftProvider);
    } catch (e) {
      print("Error signing in with Microsoft: $e");
      return null;
    }
  }
}