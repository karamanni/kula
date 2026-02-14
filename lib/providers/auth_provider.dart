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

  // 🟢 YENİ EKLENEN FONKSİYON: Profil güncellemelerini anında yansıtmak için
  Future<void> reloadUser() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      UserModel? freshUser = await _dbService.getUser(currentUser.uid);
      if (freshUser != null) {
        _userModel = freshUser;
        notifyListeners(); // Arayüzü tetikle
      }
    }
  }

  // --- GOOGLE İLE GİRİŞ FONKSİYONU ---
  Future<bool> signInWithGoogle() async {
    try {
      // 1. Google Penceresini Aç
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) return false; // Kullanıcı vazgeçti

      // 2. Kimlik Bilgilerini Al
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      // 3. Firebase Kimlik Kartını Oluştur
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: null, 
        idToken: googleAuth.idToken,
      );

      // 4. Firebase Girişi
      UserCredential userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      User? curUser = userCredential.user;

      if (curUser != null) {
        // --- Veritabanı Kayıt İşlemleri ---
        UserModel? existingUser = await _dbService.getUser(curUser.uid);

        if (existingUser == null) {
          String displayName = curUser.displayName ?? "İsimsiz Kullanıcı";
          
          // Artık displayName yerine curUser.email'i gönderiyoruz
          String newRefCode = _dbService.generateReferralCode(curUser.email!); 

          _userModel = UserModel(
            uid: curUser.uid,
            email: curUser.email!,
            displayName: displayName,
            // photoUrl: curUser.photoURL, // UserModel'de photoUrl yok, profileImageUrl var
            profileImageUrl: curUser.photoURL,
            referralCode: newRefCode, // Artık e-posta adresini referans kodu yapacak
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
      // 1. Puan Belirleme: Davet kodu varsa 50, yoksa 20 puan
      int initialPoints = (invitedByCode != null && invitedByCode.isNotEmpty) ? 30 : 20;

      _userModel = UserModel(
        uid: r.user!.uid, 
        email: email, 
        displayName: name, 
        totalPoints: initialPoints, // Dinamik puan
        referralCode: _dbService.generateReferralCode(email), // İsim yerine email yaptık
      );

      // 2. Yeni Kullanıcıyı Kaydet
      await _dbService.saveUser(_userModel!);

      // 3. Davet Eden Kişiyi Ödüllendir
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
        // address: address, // UserModel'de address yok, gerekirse location kullanılabilir
        // profession: profession, // UserModel'de education var, profession yok
        education: profession, // Profession'ı education alanına yazıyoruz (veya modelde eklenmeli)
        // skills: skills.split(',').map((e) => e.trim()).toList(), // UserModel'de skills yok
        totalPoints: _userModel!.totalPoints + bonus, 
        isProfileComplete: true,
        referralCode: _userModel!.referralCode, 
        // Mevcut diğer verileri koru
        profileImageUrl: _userModel!.profileImageUrl,
        rating: _userModel!.rating,
        ratingCount: _userModel!.ratingCount, // 🟢 DÜZELTİLDİ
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
        // education: _userModel!.education, // Yukarıda profession olarak set edildi
        reservedPoints: _userModel!.reservedPoints, // 🟢 EKSİKTİ, EKLENDİ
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