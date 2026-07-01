import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/db_service.dart';

class AppProvider extends ChangeNotifier {
  final _auth = AuthService();
  final db    = DatabaseService();

  AppUser? _user;
  bool _loading = false;

  AppUser? get user    => _user;
  bool get isLoading   => _loading;
  bool get isOwner     => _user?.role == 'owner';
  bool get isManager   => _user?.role == 'manager';
  bool get isLoggedIn  => _user != null;

  Stream<User?> get authStream => _auth.authState;

  void _setLoading(bool v) { _loading = v; notifyListeners(); }

  // ইনফিনিট লুপ ফিক্সড ভার্সন
  Future<AppUser?> loadUser() async {
    // ইউজার যদি অলরেডি লোড করা থাকে, তবে নতুন করে লোড বা নোটিফাই করবে না
    if (_user != null) return _user;

    final fetchedUser = await _auth.fetchCurrentUser();
    if (fetchedUser != _user) {
      _user = fetchedUser;
      // মাইক্রোপ্রজেক্ট রেন্ডারিং এরর এড়াতে পোস্ট ফ্রেম কলব্যাক ব্যবহার করা নিরাপদ
      Future.microtask(() => notifyListeners());
    }
    return _user;
  }

  Future<String?> signIn(String email, String password) async {
    _setLoading(true);
    final err = await _auth.signIn(email, password);
    if (err == null) {
      _user = null; // সাইন ইন করার পর ফ্রেশ ডেটা টানার জন্য ক্লিয়ার করা হলো
      await loadUser();
    }
    _setLoading(false);
    return err;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _user = null;
    notifyListeners();
  }

  Future<String?> createManager(String email, String password, String name) async {
    if (_user == null) return 'Not authenticated';
    return _auth.createManager(
      email: email,
      password: password,
      name: name,
      ownerUid: _user!.uid,
    );
  }
}