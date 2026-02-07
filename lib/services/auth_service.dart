import 'package:firebase_auth/firebase_auth.dart';
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  Stream<User?> get user => _auth.authStateChanges();
  Future<UserCredential?> signIn(String e, String p) async => await _auth.signInWithEmailAndPassword(email: e, password: p);
  Future<UserCredential?> signUp(String e, String p) async => await _auth.createUserWithEmailAndPassword(email: e, password: p);
  Future<void> signOut() async => await _auth.signOut();
}
