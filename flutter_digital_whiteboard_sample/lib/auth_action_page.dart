import 'package:flutter/material.dart';
import 'email_verification.dart';

class AuthActionPage extends StatefulWidget{
  const AuthActionPage({super.key});

  @override
  State<AuthActionPage> createState() => _AuthActionPageState();
}

class _AuthActionPageState extends State<AuthActionPage>{
  
  String message = 'Processing...';

  @override
  void initState() {
    super.initState();
    _handleAction();
  }

  Future<void> _handleAction() async {
    try{
      message = await completeEmailVerification();
    } catch (e){
      setState(() => message = 'Error: $e');
    }
  }
  
  @override
  Widget build(BuildContext context){
    return Scaffold(
      body: Center(child: Text(message)),
    );
  }
}