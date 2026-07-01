import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db   = FirebaseFirestore.instance;

  Stream<User?> get authState => _auth.authStateChanges();
  User? get currentFirebaseUser => _auth.currentUser;

  Future<AppUser?> fetchCurrentUser() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    final doc = await _db.collection('users').doc(u.uid).get();
    if (!doc.exists) return null;
    return AppUser.fromDoc(doc);
  }

  /// Returns null on success, error string on failure
  Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Create manager account (called from owner's device).
  /// Returns null on success, error string on failure.
  Future<String?> createManager({
    required String email,
    required String password,
    required String name,
    required String ownerUid,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _db.collection('users').doc(cred.user!.uid).set({
        'email': email.trim(),
        'name': name.trim(),
        'role': 'manager',
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': ownerUid,
      });
      return null;
    } on FirebaseAuthException catch (e) {
      return _authError(e.code);
    }
  }

  String _authError(String code) {
    switch (code) {
      case 'user-not-found':      return 'No account found with this email.';
      case 'wrong-password':      return 'Incorrect password.';
      case 'invalid-credential':  return 'Invalid email or password.';
      case 'invalid-email':       return 'Please enter a valid email address.';
      case 'user-disabled':       return 'This account has been disabled.';
      case 'email-already-in-use':return 'An account already exists with this email.';
      case 'weak-password':       return 'Password must be at least 6 characters.';
      case 'too-many-requests':   return 'Too many attempts. Please try again later.';
      default:                    return 'Authentication failed. Please try again.';
    }
  }
}
