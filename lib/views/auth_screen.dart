import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
// Alias'ı kaldırdık, doğrudan paketi çağırıyoruz
import 'package:google_sign_in/google_sign_in.dart'; 
import '../services/database_service.dart';
import '../models/user_model.dart';

class AuthProvider with ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  UserModel? _userModel;

  // Standart tanımlama
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  UserModel? get userModel => _userModel;
  UserModel? get user => _userModel; 
  bool get isAuthenticated => FirebaseAuth.instance.currentUser != null;
  int get points => _userModel?.totalPoints ?? 0;
  bool get isProfileComplete => _userModel?.isProfileComplete ?? false;

  AuthProvider() { FirebaseAuth.instance.authStateChanges().listen(_onStateChanged); }

  Future<void> _onStateChanged(User? u) async {
    if (u != null) {
      _userModel = await _dbService.getUser(u.uid);
      notifyListeners();
    } else { 
      _userModel = null; 
      notifyListeners(); 
    }
  }

  // Profil güncellemelerini anında yansıtmak için
  Future<void> reloadUser() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      UserModel? freshUser = await _dbService.getUser(currentUser.uid);
      if (freshUser != null) {
        _userModel = freshUser;
        notifyListeners(); 
      }
    }
  }

  // --- GOOGLE İLE GİRİŞ FONKSİYONU ---
  Future<bool> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) return false; 

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: null, 
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      User? curUser = userCredential.user;

      if (curUser != null) {
        UserModel? existingUser = await _dbService.getUser(curUser.uid);

        if (existingUser == null) {
          String displayName = curUser.displayName ?? "İsimsiz Kullanıcı";
          String newRefCode = _dbService.generateReferralCode(curUser.email!); 

          _userModel = UserModel(
            uid: curUser.uid,
            email: curUser.email!,
            displayName: displayName,
            profileImageUrl: curUser.photoURL,
            referralCode: newRefCode, 
            totalPoints: 20, 
            isProfileComplete: false,
          );
          
          await _dbService.saveUser(_userModel!);
        } else {
          _userModel = existingUser;
        }
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint("Google Sign In Hatası: $e");
      return false; 
    }
    return false;
  }

  Future<void> signIn(String email, String password) async { 
    await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password); 
  }

  Future<void> signUpWithInfo(String email, String password, String name, {String? invitedByCode}) async {
    UserCredential r = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
    
    if (r.user != null) {
      int initialPoints = (invitedByCode != null && invitedByCode.isNotEmpty) ? 30 : 20;

      _userModel = UserModel(
        uid: r.user!.uid, 
        email: email, 
        displayName: name, 
        totalPoints: initialPoints, 
        referralCode: _dbService.generateReferralCode(email), 
      );

      await _dbService.saveUser(_userModel!);

      if (invitedByCode != null && invitedByCode.isNotEmpty) {
        await _dbService.rewardReferrer(invitedByCode, 20);
      }

      notifyListeners();
    }
  }

  Future<void> updateProfile({
    required String displayName, 
    required String phoneNumber, 
    required String address, 
    required String profession, 
    required String skills
  }) async {
    if (_userModel != null) {
      int bonus = !_userModel!.isProfileComplete ? 80 : 0;
      
      _userModel = UserModel(
        uid: _userModel!.uid, 
        email: _userModel!.email, 
        displayName: displayName, 
        phoneNumber: phoneNumber, 
        // address: address, // Modelde address alanı olmadığı için kullanılmıyor
        // profession ve skills modelde olmadığı için şimdilik education'a ekliyoruz veya yoksayıyoruz
        education: profession, 
        totalPoints: _userModel!.totalPoints + bonus, 
        isProfileComplete: true,
        referralCode: _userModel!.referralCode, 
        
        // Diğer verileri koru
        profileImageUrl: _userModel!.profileImageUrl,
        rating: _userModel!.rating,
        
        // 🔴 ESKİSİ: totalRatings: _userModel!.ratingCount
        // 🟢 YENİSİ (DÜZELTİLDİ):
        ratingCount: _userModel!.ratingCount, 
        
        kulaScore: _userModel!.kulaScore,
        successfulHelps: _userModel!.successfulHelps,
        successfulSupports: _userModel!.successfulSupports,
        badges: _userModel!.badges,
        penaltyCount: _userModel!.penaltyCount,
        canPostListing: _userModel!.canPostListing,
        location: _userModel!.location,
        accountStatus: _userModel!.accountStatus,
        age: _userModel!.age,
        gender: _userModel!.gender,
        reservedPoints: _userModel!.reservedPoints,
      );
      
      await _dbService.saveUser(_userModel!);
      notifyListeners();
    }
  }

  Future<void> signOut() async { 
    await _googleSignIn.signOut(); 
    await FirebaseAuth.instance.signOut(); 
    notifyListeners(); 
  }
  
  void addDailyPoint() async { 
    if (_userModel != null) { 
      await _dbService.updatePoints(_userModel!.uid, _userModel!.totalPoints + 1); 
      _onStateChanged(FirebaseAuth.instance.currentUser); 
    } 
  }
}