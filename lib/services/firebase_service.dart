import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  Future<User?> register(String email, String password, String name) async {
    UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _db.child('users/${cred.user!.uid}').set({
      'name': name,
      'email': email,
    });
    return cred.user;
  }

  Future<User?> login(String email, String password) async {
    UserCredential cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return cred.user;
  }

  Future<void> logout() async => await _auth.signOut();

  Future<void> addToCart(String uid, Map<String, dynamic> product) async {
    await _db.child('cart/$uid').push().set(product);
  }

  Future<void> clearCart(String uid) async {
    await _db.child('cart/$uid').remove();
  }
}
