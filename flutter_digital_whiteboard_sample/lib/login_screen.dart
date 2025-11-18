import 'dart:ui'; // For ImageFilter.blur
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:flutter_digital_whiteboard/widgets/resend_email_button.dart';
import 'widgets/login_button.dart';
import 'widgets/sign_up_button.dart';

// NEW: password-only reset card
import 'forgot_reset.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controllers
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Firebase
  final user = FirebaseAuth.instance.currentUser;
  final actionCodeSettings = ActionCodeSettings(
    url: 'https://callisto-whiteboard.web.app/auth/action?mode=verifyEmail',
    handleCodeInApp: true,
  );

  // State
  String? error;
  bool isLoggedIn = false;
  bool _obscure = true;
  bool _isLoading = false;

  // Toggle between Login form and ResetPasswordCard
  bool _showForgot = false;

  Future<void> _handleLogin() async {
    setState(() {
      error = null;
      _isLoading = true;
    });

    final enteredEmail = _emailController.text.trim();
    final enteredPassword = _passwordController.text.trim();

    if (user != null && !user!.emailVerified) {
      try {
        await user!.sendEmailVerification(actionCodeSettings);
        await FirebaseAuth.instance.signOut();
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
      debugPrint('Signed in: uid=${cred.user?.uid}, verified=${cred.user?.emailVerified}');
      setState(() {
        isLoggedIn = true;
        _isLoading = false;
      });
    } on FirebaseAuthException catch (e) {
      setState(() {
        error = e.message;
        _isLoading = false;
      });
    } catch (e) {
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
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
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
          // Background image (same as landing page)
          Image.asset('assets/temppic.png', fit: BoxFit.cover),

          // Gradient overlay for contrast
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.black26, Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // Frosted card (we swap inner content only)
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    width: 520,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.4),
                        width: 1.5,
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      child: _showForgot
                          ? ResetPasswordCard(
                              key: const ValueKey('reset-card'),
                              onClose: () => setState(() => _showForgot = false),
                            )
                          : _LoginForm(
                              key: const ValueKey('login-card'),
                              emailController: _emailController,
                              passwordController: _passwordController,
                              error: error,
                              isLoading: _isLoading,
                              isLoggedIn: isLoggedIn,
                              obscure: _obscure,
                              onToggleObscure: () =>
                                  setState(() => _obscure = !_obscure),
                              onLogin: _handleLogin,
                              onForgot: () => setState(() => _showForgot = true),
                            ),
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

/// Login form (SRP: stateless; parent owns state/mutations).
class _LoginForm extends StatelessWidget {
  const _LoginForm({
    super.key,
    required this.emailController,
    required this.passwordController,
    required this.error,
    required this.isLoading,
    required this.isLoggedIn,
    required this.obscure,
    required this.onToggleObscure,
    required this.onLogin,
    required this.onForgot,
  });

  final TextEditingController emailController;
  final TextEditingController passwordController;
  final String? error;
  final bool isLoading;
  final bool isLoggedIn;
  final bool obscure;

  final VoidCallback onToggleObscure;
  final VoidCallback onLogin;
  final VoidCallback onForgot;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Title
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
            child: Text(error!, style: const TextStyle(color: Colors.white)),
          ),
          const SizedBox(height: 16),
        ],

        // Email
        TextField(
          controller: emailController,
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
          controller: passwordController,
          obscureText: obscure,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => onLogin(),
          decoration: InputDecoration(
            labelText: 'Password',
            filled: true,
            fillColor: Colors.white.withOpacity(0.85),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            suffixIcon: IconButton(
              onPressed: onToggleObscure,
              icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Action buttons (Login / Sign Up / Forgot Password)
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            // Login button (disabled while loading)
            Opacity(
              opacity: isLoading ? 0.6 : 1.0,
              child: AbsorbPointer(
                absorbing: isLoading,
                child: LoginButton(onPressed: onLogin),
              ),
            ),

            // Sign up button (existing)
            if (!isLoggedIn) const SignUpButton(),

            // NEW: Forgot password button styled like action buttons
            ElevatedButton(
              onPressed: onForgot,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.blueAccent,
                padding:
                    const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Forgot my password',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Loading spinner
        if (isLoading)
          const Padding(
            padding: EdgeInsets.only(top: 8.0),
            child: CircularProgressIndicator(),
          ),
      ],
    );
  }
}
