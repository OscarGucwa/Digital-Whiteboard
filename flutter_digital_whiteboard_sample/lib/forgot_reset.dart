import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

/// ---------------------------------------------------------------------------
/// ResetPasswordCard
/// ---------------------------------------------------------------------------
/// Self-contained card to send a password-reset email via Firebase Auth.
///
/// SOLID:
/// - SRP: Only handles password reset UX.
/// - DIP: Accepts an injected FirebaseAuth (defaults to instance).
class ResetPasswordCard extends StatefulWidget {
  const ResetPasswordCard({
    super.key,
    this.firebaseAuth,
    required this.onClose,
  });

  final FirebaseAuth? firebaseAuth;
  final VoidCallback onClose;
  
  @override
  State<ResetPasswordCard> createState() => _ResetPasswordCardState();
}

class _ResetPasswordCardState extends State<ResetPasswordCard> {
  late final FirebaseAuth _auth;
  final _emailCtrl = TextEditingController();

  DateTime? _lastResetRequest;
  static const Duration _resetCooldown = Duration(seconds: 60);

  int _cooldownRemaining = 0;
  Timer? _cooldownTimer;

  String? _error;
  String? _info;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _auth = widget.firebaseAuth ?? FirebaseAuth.instance;
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
  _cooldownRemaining = _resetCooldown.inSeconds;

  _cooldownTimer?.cancel();
  _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
    if (!mounted) {
      timer.cancel();
      return;
    }

    setState(() {
      _cooldownRemaining--;
      if (_cooldownRemaining <= 0) {
        timer.cancel();
      }
      });
    });
  }

  Future<void> _sendPasswordReset() async {
    if (_busy) return;


  if (_cooldownRemaining > 0) {
    setState(() {
      _error =
          'Please wait $_cooldownRemaining seconds before requesting another reset email.';
      _info = null;
    });
    return;
  }

  setState(() {
    _error = null;
    _info = null;
    _busy = true;
  });

  final email = _emailCtrl.text.trim();

  
  if (email.isEmpty) {
    setState(() {
      _error = 'Please enter your email address.';
      _busy = false;
    });
    return;
  }

  _lastResetRequest = DateTime.now();
  _startCooldown();

  try {
    await _auth.sendPasswordResetEmail(email: email);

    setState(() {
      _info =
          'If an account exists for "$email", a password reset email has been sent.';
    });
  } on FirebaseAuthException catch (e) {
    setState(() {
      _error = e.message ?? 'Could not send reset email. Please try again.';
    });
  } catch (_) {
    setState(() {
      _error = 'Unexpected error. Please try again.';
    });
  } finally {
    if (mounted) {
      setState(() => _busy = false);
    }
  }
}

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 520,
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.25),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.4), width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header row: Title + Close
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Reset your password',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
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
                ),
                IconButton(
                  tooltip: 'Back to Sign In',
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close, color: Colors.blueAccent),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Email field
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: 'Email',
                filled: true,
                fillColor: Colors.white.withOpacity(0.85),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onSubmitted: (_) => _sendPasswordReset(),
            ),
            const SizedBox(height: 12),

            // Banners
            if (_error != null)
              _Banner(text: _error!, color: Colors.redAccent.withOpacity(0.9)),
            if (_info != null)
              _Banner(text: _info!, color: Colors.green.withOpacity(0.9)),

            const SizedBox(height: 16),

            // Send reset link button
            ElevatedButton(
              onPressed: _busy ? null : _sendPasswordReset,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.blueAccent,
                padding:
                    const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                    'Send reset link',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small banner for info/errors.
class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white)),
    );
  }
}
