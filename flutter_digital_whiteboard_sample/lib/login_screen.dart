import 'dart:ui'; // For ImageFilter.blur
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Keep your existing widgets:
import 'package:flutter_digital_whiteboard/widgets/resend_email_button.dart';
import 'widgets/login_button.dart';
import 'widgets/sign_up_button.dart';
import 'create_account_page.dart'; // if used elsewhere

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
    handleCodeInApp: true,
  );

  String? error;
  bool isLoggedIn = false;
  bool _obscure = true;
  bool _isLoading = false;

  Future<void> _handleLogin() async {
    setState(() {
      error = null;
      _isLoading = true;
    });

    final enteredEmail = _emailController.text.trim();
    final enteredPassword = _passwordController.text.trim();

    debugPrint("Email: $enteredEmail | Password: $enteredPassword");

    if (user != null && !user!.emailVerified) {
      try {
        await user!.sendEmailVerification(actionCodeSettings);
        await FirebaseAuth.instance.signOut();
      } catch (e) {
        debugPrint('Error sending verification: $e');
      } finally {
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: enteredEmail,
        password: enteredPassword,
      );
      debugPrint('YES - Signed in: uid=${cred.user?.uid}, verified=${cred.user?.emailVerified}');
      setState(() {
        isLoggedIn = true;
        _isLoading = false;
      });
    } on FirebaseAuthException catch (e) {
      debugPrint('NO - FirebaseAuthException: code=${e.code}, message=${e.message}');
      setState(() {
        error = e.message;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('NO - Unknown error: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Sign In'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blueAccent, Colors.lightBlue],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 🖼️ Same background image as LandingPage
          Image.asset(
            'assets/temppic.png',
            fit: BoxFit.cover,
          ),

          // 🎨 Soft top gradient for contrast
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.black26, Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // 🌫️ Frosted/blurred card with form
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    width: 520, // looks good on web; shrinks on mobile
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.4),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Welcome to the Digital Whiteboard',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                offset: Offset(1, 1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Error banner
                        if (error != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withOpacity(0.85),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              error!,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Email
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.username, AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Email',
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.85),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Password
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscure,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => _handleLogin(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.85),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscure = !_obscure),
                              icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Buttons row (uses your existing custom buttons)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            // You can disable while loading to prevent double taps
                            Opacity(
                              opacity: _isLoading ? 0.6 : 1.0,
                              child: AbsorbPointer(
                                absorbing: _isLoading,
                                child: LoginButton(onPressed: _handleLogin),
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (!isLoggedIn) const SignUpButton(),
                            if (isLoggedIn) const ResendEmailButton(),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Loading indicator
                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.only(top: 8.0),
                            child: CircularProgressIndicator(),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
