import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ResendEmailButton extends StatelessWidget{
  const ResendEmailButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        final user = FirebaseAuth.instance.currentUser;
        try{
          user!.sendEmailVerification(
            ActionCodeSettings(
              url: 'https://callisto-whiteboard.web.app/auth/action?mode=verifyEmail',
              handleCodeInApp: true, //app will process link with oobcode and mode
            )
          );
        } catch (e){
          debugPrint('Error: $e');
        }
        
      },
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        'Resend Email',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}