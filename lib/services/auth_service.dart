import 'package:firebase_auth/firebase_auth.dart';

/// Every Firebase Authentication call lives here. Screens call these methods
/// and show friendly messages from [authMessage]; they never call
/// FirebaseAuth directly.
class AuthService {
  AuthService([this._injected]);
  final FirebaseAuth? _injected;

  // Resolved lazily so constructing the service never touches Firebase
  // before Firebase.initializeApp() (and so widget tests can build forms).
  FirebaseAuth get _auth => _injected ?? FirebaseAuth.instance;

  /// Stable stream (created once) so AuthGate does not resubscribe on rebuild.
  late final Stream<User?> authState = _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> register({required String email, required String password}) =>
      _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);

  Future<UserCredential> signIn({required String email, required String password}) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() => _auth.signOut();
}

/// Turns Firebase Auth error codes into safe, helpful text (never raw errors).
String authMessage(FirebaseAuthException e) => switch (e.code) {
      'invalid-email' => 'That email address is not valid.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Email or password is incorrect.',
      'email-already-in-use' => 'An account already exists for that email. Try signing in.',
      'weak-password' => 'Password must be at least 6 characters.',
      'too-many-requests' => 'Too many attempts. Wait a minute and try again.',
      'network-request-failed' => 'No connection. Check your network and try again.',
      'operation-not-allowed' => 'Email/password sign-in is not enabled for this project.',
      _ => 'Sign-in failed. Check your details and try again.',
    };

String? validateEmail(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Enter your email.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Enter a valid email address.';
  return null;
}

String? validatePassword(String? v) {
  if ((v ?? '').isEmpty) return 'Enter your password.';
  if (v!.length < 6) return 'Password must be at least 6 characters.';
  return null;
}
