## Testing Plan: Login Feature

**Features:** KAN-54 develop create new account and KAN-55 verify email

**Code Under Test:** `_handleLogin()` method in login_screen.dart

**Testable Aspects:**
- `signInWithEmailAndPassword()` call
- `_isLoading` field
- `isLoggedIn` field
- `error` field
- `sendEmailVerification()` call for unverified users
- Return values (bool: success/failure)

**Unit Tests:**
1. Successful login sets `isLoggedIn = true`, clears `_isLoading`, returns true.
2. FirebaseAuthException sets `error`, clears `_isLoading`, returns false.
3. Unverified user sends verification email, signs out, clears `_isLoading`, returns false.

**Purpose:** Ensures correct login behavior and proper state updates across success, failure, and unverified email flows.
