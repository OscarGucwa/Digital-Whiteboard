import 'package:firebase_auth/firebase_auth.dart';

Future<String> completeEmailVerification() async {
  final uri = Uri.base;
  final mode = uri.queryParameters['mode']; //mode: what action we are doing (verifyEmail)
  final oobCode = uri.queryParameters['oobCode']; //unique one-time token in link

  if (mode == 'verifyEmail' && oobCode != null) {
    await FirebaseAuth.instance.applyActionCode(oobCode);
    await FirebaseAuth.instance.currentUser?.reload();
    return 'Email verified';
  }
  return 'Nothing to verify';
}