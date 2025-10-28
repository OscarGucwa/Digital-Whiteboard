import 'dart:ui'; // For ImageFilter.blur
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_digital_whiteboard/widgets/resend_email_button.dart';
import 'widgets/login_button.dart';
import 'widgets/sign_up_button.dart';
import 'create_account_page.dart'; // Optional import if used elsewhere

/// ---------------------------------------------------------------------------
/// LoginScreen
/// ---------------------------------------------------------------------------
/// Provides a login interface for existing users.
///
/// Features:
/// - Background logo with gradient overlay.
/// - Blurred glass login card with email & password fields.
/// - Toggles for password visibility and loading state.
/// - Displays login errors and success states.
/// - Uses Firebase Authentication for sign-in and email verification.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// Manages form logic, Firebase authentication, UI state, and error handling.
class _LoginScreenState extends State<LoginScreen> {
  // Controllers for email and password text fields
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Firebase references
  final user = FirebaseAuth.instance.currentUser;
  final actionCodeSettings = ActionCodeSettings(
    url: 'https://callisto-whiteboard.web.app/auth/action?mode=verifyEmail',
    handleCodeInApp: true, // Link opens inside app for verification
  );

  // UI state variables
  String? error;          // Stores error messages for display
  bool isLoggedIn = false; // Tracks if user is logged in
  bool _obscure = true;    // Toggles password visibility
  bool _isLoading = false; // Shows spinner while processing login

 
  /// Handles user sign-in through Firebase Authentication.
  ///
  /// Steps:
  /// 1. Reads email and password from text fields.
  /// 2. Validates and signs in with Firebase.
  /// 3. Sends verification link if email not verified.
  /// 4. Updates UI state (loading, success, or error).
  Future<void> _handleLogin() async {
    setState(() {
      error = null;
      _isLoading = true; // Activate loading spinner
    });

    // Retrieve trimmed input values
    final enteredEmail = _emailController.text.trim();
    final enteredPassword = _passwordController.text.trim();

    debugPrint("Email: $enteredEmail | Password: $enteredPassword");

    // Handle unverified user case
    if (user != null && !user!.emailVerified) {
      try {
        await user!.sendEmailVerification(actionCodeSettings);
        await FirebaseAuth.instance.signOut(); // Sign out until verified
      } catch (e) {
        debugPrint('Error sending verification: $e');
      } finally {
        setState(() => _isLoading = false);
      }
      return;
    }

    // Attempt login
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: enteredEmail,
        password: enteredPassword,
      );

      // Log success to console
      debugPrint(
          'YES - Signed in: uid=${cred.user?.uid}, verified=${cred.user?.emailVerified}');
      setState(() {
        isLoggedIn = true;
        _isLoading = false;
      });
    }

    // Firebase-specific errors
    on FirebaseAuthException catch (e) {
      debugPrint(
          'NO - FirebaseAuthException: code=${e.code}, message=${e.message}');
      setState(() {
        error = e.message; // Show readable error to user
        _isLoading = false;
      });
    }

    // Generic errors
    catch (e) {
      debugPrint('NO - Unknown error: $e');
      setState(() => _isLoading = false);
    }
  }


  /// Disposes controllers to prevent memory leaks when widget is destroyed.
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }


  /// Builds the login screen UI:
  /// - Gradient app bar with back arrow and title.
  /// - Blurred glass login form with animations and validation states.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, // Allows background to show behind app bar
      appBar: AppBar(
        title: const Text('Sign In', style: TextStyle(color: Colors.white)),
        elevation: 0,
        backgroundColor: Colors.transparent, // Transparent for overlay effect
        iconTheme: const IconThemeData(color: Colors.white), // White back arrow
        flexibleSpace: Container(
          // Gradient overlay for AppBar background
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blueAccent, Colors.lightBlue],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),

      // Page body: background image + blurred login card
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background image (same as landing page)
          Image.asset('assets/temppic.png', fit: BoxFit.cover),

          // Soft dark gradient overlay to improve text contrast
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.black26, Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // Blurred login card with form fields and buttons
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16), // Rounded card corners
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12), // Blur effect
                  child: Container(
                    width: 520,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25), // Frosted background
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.4),
                        width: 1.5,
                      ),
                    ),

                    // Card content: title, fields, buttons, and error banner
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title text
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

                        // Error banner (appears only if login fails)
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

                        // Email text field
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [
                            AutofillHints.username,
                            AutofillHints.email
                          ],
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

                        // Password text field
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscure, // Toggles hidden/shown state
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => _handleLogin(), // Enter key = login
                          decoration: InputDecoration(
                            labelText: 'Password',
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.85),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            // Visibility toggle button
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(_obscure
                                  ? Icons.visibility
                                  : Icons.visibility_off),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

 
                        // Action buttons row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            // Login button (disabled while loading)
                            Opacity(
                              opacity: _isLoading ? 0.6 : 1.0,
                              child: AbsorbPointer(
                                absorbing: _isLoading,
                                child: LoginButton(onPressed: _handleLogin),
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (!isLoggedIn) const SignUpButton(), // Sign-up option
                            if (isLoggedIn)
                              const ResendEmailButton(), // Resend verification link
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Loading spinner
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
