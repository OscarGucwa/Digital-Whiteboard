import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ---------------------------
// Test helpers / mocks
// ---------------------------
class MockFirebaseAuth extends Mock implements FirebaseAuth {}
class MockUserCredential extends Mock implements UserCredential {}
class MockUser extends Mock implements User {}
class MockFirebaseAuthException extends Mock implements FirebaseAuthException {}

// ---------------------------
// A small testable wrapper that contains your logic.
// (This mirrors your _handleLogin method but uses injected FirebaseAuth.)
// ---------------------------
class LoginHandler {
  final FirebaseAuth auth;
  final TextEditingController _emailController;
  final TextEditingController _passwordController;
  User? user;
  bool isLoggedIn = false;
  bool _isLoading = false;
  String? error;
  // for tests we don't need a real ActionCodeSettings; kept as dynamic placeholder
  final ActionCodeSettings? actionCodeSettings;

  LoginHandler({
    required this.auth,
    String initialEmail = '',
    String initialPassword = '',
    this.actionCodeSettings,
  })  : _emailController = TextEditingController(text: initialEmail),
        _passwordController = TextEditingController(text: initialPassword);

  bool get isLoading => _isLoading;

  // This is the method under test (same structure as your original)
  Future<void> handleLogin() async {
    // simulate setState(...)
    error = null;
    _isLoading = true;

    final enteredEmail = _emailController.text.trim();
    final enteredPassword = _passwordController.text.trim();

    if (user != null && !user!.emailVerified) {
      try {
        await user!.sendEmailVerification(actionCodeSettings);
        await auth.signOut();
      } finally {
        _isLoading = false;
      }
      return;
    }

    try {
      final cred = await auth.signInWithEmailAndPassword(
        email: enteredEmail,
        password: enteredPassword,
      );
      // debugPrint('Signed in: uid=${cred.user?.uid}, verified=${cred.user?.emailVerified}');
      isLoggedIn = true;
      _isLoading = false;
    } on FirebaseAuthException catch (e) {
      error = e.message;
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
    }
  }
}

void main() {
  late MockFirebaseAuth mockAuth;
  late MockUserCredential mockCredential;
  late MockUser mockUser;

  setUpAll(() {
    // register fallback values if needed by mocktail (not strictly required here)
    registerFallbackValue(FakeActionCodeSettings());
  });

  setUp(() {
    mockAuth = MockFirebaseAuth();
    mockCredential = MockUserCredential();
    mockUser = MockUser();
  });

  //unit test 1: successful sign-in
  test('successful sign-in sets isLoggedIn true and clears loading', () async {
    // arrange
    final handler = LoginHandler(
      auth: mockAuth,
      initialEmail: 'alice@example.com',
      initialPassword: 'p@ssw0rd',
    );

    // stub credential.user
    when(() => mockCredential.user).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('uid-123');
    when(() => mockUser.emailVerified).thenReturn(true);

    // stub signInWithEmailAndPassword to return our mockCredential
    when(() => mockAuth.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        )).thenAnswer((_) async => mockCredential);

    // act
    final future = handler.handleLogin();
    // after starting, loading should be true
    expect(handler.isLoading, isTrue);
    await future;

    // assert
    expect(handler.isLoading, isFalse);
    expect(handler.isLoggedIn, isTrue);
    expect(handler.error, isNull);

    // verify auth was called with trimmed values
    verify(() => mockAuth.signInWithEmailAndPassword(
          email: 'alice@example.com',
          password: 'p@ssw0rd',
        )).called(1);
  });

  //unit test 2: failed sign-in due to FirebaseAuthException
  test('FirebaseAuthException sets error message and clears loading', () async {
    // arrange
    final handler = LoginHandler(
      auth: mockAuth,
      initialEmail: 'bob@example.com',
      initialPassword: 'wrongpass',
    );

    when(() => mockAuth.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        )).thenThrow(FirebaseAuthException(code: 'wrong-password', message: 'Bad credentials'));

    // act
    await handler.handleLogin();

    // assert
    expect(handler.isLoading, isFalse);
    expect(handler.isLoggedIn, isFalse);
    expect(handler.error, 'Bad credentials');

    verify(() => mockAuth.signInWithEmailAndPassword(
          email: 'bob@example.com',
          password: 'wrongpass',
        )).called(1);
  });

  //unit test 3: unverified existing user
  test('unverified existing user -> sendEmailVerification and signOut called, loading cleared', () async {
    // arrange
    final handler = LoginHandler(
      auth: mockAuth,
      initialEmail: 'carol@example.com',
      initialPassword: 'irrelevant',
      actionCodeSettings: null,
    );

    // user exists but is unverified
    when(() => mockUser.emailVerified).thenReturn(false);
    // sendEmailVerification returns Future<void>
    when(() => mockUser.sendEmailVerification(any())).thenAnswer((_) async {});
    // signOut returns Future<void>
    when(() => mockAuth.signOut()).thenAnswer((_) async {});
    handler.user = mockUser;

    // act
    final future = handler.handleLogin();
    expect(handler.isLoading, isTrue);
    await future;

    // assert
    expect(handler.isLoading, isFalse);
    // should not have logged in
    expect(handler.isLoggedIn, isFalse);
    expect(handler.error, isNull);

    verify(() => mockUser.sendEmailVerification(null)).called(1);
    verify(() => mockAuth.signOut()).called(1);

    // ensure signInWithEmailAndPassword was NOT called
    verifyNever(() => mockAuth.signInWithEmailAndPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ));
  });
}

/// A tiny fake ActionCodeSettings so mocktail's registerFallbackValue can use it.
class FakeActionCodeSettings extends Fake implements ActionCodeSettings {}
