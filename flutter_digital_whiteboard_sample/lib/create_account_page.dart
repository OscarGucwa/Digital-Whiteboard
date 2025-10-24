import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_digital_whiteboard/create_account.dart';
import 'package:flutter_digital_whiteboard/login_screen.dart';
import 'widgets/login_button.dart';
import 'my_home_page.dart';
import 'auth_gate.dart';

class CreateAccountPage extends StatefulWidget{
  const CreateAccountPage({super.key});

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController1 = TextEditingController();
  final TextEditingController _passwordController2 = TextEditingController();
  String? error;

  Future<void> _handeSignUp() async{
    setState(() => error = null);
    final enteredEmail = _emailController.text.trim();
    final enteredPassword = _passwordController1.text.trim();
    final confirmPassword = _passwordController2.text.trim();

    debugPrint("Email: $enteredEmail | Password: $enteredPassword");

    try{
      signUpAndVerify(
        email: enteredEmail, 
        password: enteredPassword,
        confirmPassword: confirmPassword,
      );
    } catch (e){
      setState(() => error = e.toString());
    }

    Navigator.pushReplacement(
      context, 
      MaterialPageRoute(
        builder: (context) => const AuthGate()
      )
    );
  }

  @override
  Widget build(BuildContext context){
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
              const SizedBox(height: 10),
              const Text(
                'create account page',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.normal),
              ),
              const SizedBox(height: 20),

              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Enter your Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),

              TextField(
                controller: _passwordController1,
                decoration: const InputDecoration(
                  labelText: 'Enter your password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),

              TextField(
                controller: _passwordController2,
                decoration: const InputDecoration(
                  labelText: 'Confirm your password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context, 
                        MaterialPageRoute(
                          builder: (context) => const LoginScreen()
                        )
                      );
                    }, 
                    child: const Text('Back'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () {
                      _handeSignUp();
                    },
                    child: const Text('Create account'),)
                ]
              ),
            ],
          ),
        ),
      ),
    );
  }
}