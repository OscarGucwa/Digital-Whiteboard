import 'package:flutter/material.dart';
import 'widgets/login_button.dart';
import 'my_home_page.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();

  void _handleLogin() {
    // Optionally read the entered text
    final enteredText = _nameController.text.trim();

    // You can print it to console (optional)
    debugPrint("User entered: $enteredText");

    // No matter what, navigate to the whiteboard
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const MyHomePage()),
    );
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
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Enter your email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),

              // 🖱️ The OOP-based Login Button
              LoginButton(onPressed: _handleLogin),
            ],
          ),
        ),
      ),
    );
  }
}
