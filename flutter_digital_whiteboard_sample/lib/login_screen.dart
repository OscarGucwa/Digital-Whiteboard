import 'package:flutter/material.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Login Screen'),
        centerTitle: true,
      ),
      body: const Center(
        child: Text(
          'Login Screen Content Goes Here',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
