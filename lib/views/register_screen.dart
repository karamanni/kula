import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/user_model.dart';
import 'main_navigation_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _referralController = TextEditingController(); // Referans kodu için
  bool _isLoading = false;

  Future<void> _register() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      // 1. Firebase Auth ile kayıt yap
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final String uid = userCredential.user!.uid;
      final String refCode = _referralController.text.trim();

      // 2. Kullanıcı Modelini Hazırla (20 Puan Başlangıç Ödülü)
      final newUser = UserModel(
        uid: uid,
        email: _emailController.text.trim(),
        displayName: "", // Profil düzenlemede dolacak
        totalPoints: 20, // İLK ÜYELİK HEDİYESİ
        isProfileComplete: false,
      );

      // 3. Veritabanına kaydet
      await DatabaseService().createUser(newUser);

      // 4. EĞER REFERANS KODU VARSA: Referans sahibine 20 puan gönder
      if (refCode.isNotEmpty) {
        await DatabaseService().rewardReferrer(refCode, 20);
      }

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("YARDIMSEVER'e Katıl")),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Icon(Icons.volunteer_activism, size: 80, color: Color(0xFF2A9D8F)),
              const SizedBox(height: 20),
              const Text("Hemen üye ol, 20 İyilik Puanı kazan!", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              TextField(controller: _emailController, decoration: const InputDecoration(labelText: "E-posta", border: OutlineInputBorder())),
              const SizedBox(height: 15),
              TextField(controller: _passwordController, obscureText: true, decoration: const InputDecoration(labelText: "Şifre", border: OutlineInputBorder())),
              const SizedBox(height: 15),
              // REFERANS KODU GİRİŞİ
              TextField(
                controller: _referralController, 
                decoration: const InputDecoration(
                  labelText: "Referans Kodu (Opsiyonel)", 
                  hintText: "Arkadaşınızın kodunu girin",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.card_giftcard, color: Colors.orange),
                ),
              ),
              const SizedBox(height: 30),
              _isLoading 
                ? const CircularProgressIndicator() 
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 55)),
                    onPressed: _register, 
                    child: const Text("KAYIT OL VE PUANLARI TOPLA"),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}