import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:myshimizu/core/formatters.dart';
import 'package:myshimizu/models/app_user.dart';
import 'package:myshimizu/repositories/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final fb.FirebaseAuth _auth;

  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_toAppUser);

  AppUser? _toAppUser(fb.User? user) {
    if (user == null) return null;
    final email = user.email ?? '';
    final displayName = user.displayName?.trim() ?? '';
    return AppUser(
      uid: user.uid,
      name: displayName.isNotEmpty ? displayName : userNameFromEmail(email), 
      email: email,
    );
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code));
    }
  }

  @override
  Future<void> register({
    required String name, 
    required String email, 
    required String password
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email, 
        password: password
      );
      await credential.user?.updateDisplayName(name);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _message(String code) => switch (code) {
        'invalid-email' => 'Enter a valid email address.',
        'user-disabled' => 'This account has been disabled.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          'Incorrect email or password.',
        'email-already-in-use' => 'An account with this email already exists.',
        'weak-password' => 'Choose a stronger password (at least 6 characters).',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        'network-request-failed' =>
          'No internet connection. Check your network and try again.',
        'operation-not-allowed' =>
          'Email/password sign-in is not enabled for this project.',
        _ => 'Something went wrong ($code). Please try again.',
      };
}