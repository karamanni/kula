import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/user_model.dart';

class AuthProvider with ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  UserModel? _userModel;

  UserModel? get userModel => _userModel;
  UserModel? get user => _userModel; // Alias fix
  bool get isAuthenticated => FirebaseAuth.instance.currentUser != null;
  int get points => _userModel?.totalPoints ?? 0;
  bool get isProfileComplete => _userModel?.isProfileComplete ?? false;

  AuthProvider() { FirebaseAuth.instance.authStateChanges().listen(_onStateChanged); }

  Future<void> _onStateChanged(User? u) async {
    if (u != null) {
      _userModel = await _dbService.getUser(u.uid);
      notifyListeners();
    } else { _userModel = null; notifyListeners(); }
  }

  Future<void> signIn(String email, String password) async { await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password); }

  Future<void> signUpWithInfo(String email, String password, String name) async {
    UserCredential r = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
    if (r.user != null) {
      _userModel = UserModel(uid: r.user!.uid, email: email, displayName: name, totalPoints: 20);
      await _dbService.saveUser(_userModel!);
      notifyListeners();
    }
  }

  Future<void> updateProfile({required String displayName, required String phoneNumber, required String address, required String profession, required String skills}) async {
    if (_userModel != null) {
      int bonus = !_userModel!.isProfileComplete ? 80 : 0;
      _userModel = UserModel(uid: _userModel!.uid, email: _userModel!.email, displayName: displayName, phoneNumber: phoneNumber, address: address, profession: profession, skills: skills.split(',').map((e) => e.trim()).toList(), totalPoints: _userModel!.totalPoints + bonus, isProfileComplete: true);
      await _dbService.saveUser(_userModel!);
      notifyListeners();
    }
  }

  Future<void> signOut() async { await FirebaseAuth.instance.signOut(); notifyListeners(); }
  void addDailyPoint() async { if (_userModel != null) { await _dbService.updatePoints(_userModel!.uid, _userModel!.totalPoints + 1); _onStateChanged(FirebaseAuth.instance.currentUser); } }
}