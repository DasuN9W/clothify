import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class UserProvider extends ChangeNotifier {
  User? _firebaseUser;
  Map<String, dynamic>? _userData;

  User? get firebaseUser => _firebaseUser;
  Map<String, dynamic>? get userData => _userData;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("users");

  /// Initialize user state on app startup
  void initializeUser() {
    _auth.authStateChanges().listen((User? user) async {
      _firebaseUser = user;
      if (user != null) {
        await fetchUserData(user.uid);
      } else {
        _userData = null;
      }
      notifyListeners();
    });
  }

  /// Fetch user data from Realtime Database
  Future<void> fetchUserData(String uid) async {
    final snapshot = await _dbRef.child(uid).get();
    if (snapshot.exists) {
      _userData = Map<String, dynamic>.from(snapshot.value as Map);
    }
    notifyListeners();
  }

  /// Register a new user
  Future<String?> registerUser({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _dbRef.child(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'name': name,
        'email': email,
      });
      _firebaseUser = cred.user;
      _userData = {'name': name, 'email': email};
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  /// Login existing user
  Future<String?> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _firebaseUser = cred.user;
      await fetchUserData(cred.user!.uid);
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  /// Logout
  Future<void> logout() async {
    await _auth.signOut();
    _firebaseUser = null;
    _userData = null;
    notifyListeners();
  }
}
