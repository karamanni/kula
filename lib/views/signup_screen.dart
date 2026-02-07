import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/database_service.dart';
import '../models/user_model.dart';
import 'main_navigation_screen.dart'; // Kayıt sonrası ana sayfaya gitmek için

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _n = TextEditingController(); // Ad Soyad
  final _e = TextEditingController(); // E-posta
  final _p = TextEditingController(); // Şifre
  final _r = TextEditingController(); // Referans Kodu
  bool _loading = false;
  final _formKey = GlobalKey<FormState>(); // Validasyon için

  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final authProvider = context.read<AuthProvider>();
      
      // 1. Firebase Auth Kaydı (Senin kodundaki mantık)
      // Not: authProvider içinde signUpWithInfo fonksiyonun olduğunu varsayıyoruz.
      // Eğer yoksa authProvider.signUp kullanıp user'ı güncelleyebilirsin.
      await authProvider.signUpWithInfo(_e.text.trim(), _p.text.trim(), _n.text.trim());
      
      final currentUser = authProvider.user;

      if (currentUser != null) {
        // 2. Kullanıcı Modeli (20 Puan Hediyeli)
        final newUser = UserModel(
          uid: currentUser.uid,
          email: _e.text.trim(),
          displayName: _n.text.trim(),
          totalPoints: 20, 
          isProfileComplete: true,
          referredBy: _r.text.isNotEmpty ? _r.text.trim() : null,
        );

        // 3. Veritabanına Yaz
        await DatabaseService().createUser(newUser);

        // 4. Referans Ödülü
        if (_r.text.isNotEmpty) {
          await DatabaseService().rewardReferrer(_r.text.trim(), 20);
        }

        if (mounted) {
          // Başarılıysa Ana Sayfaya Git ve Geçmişi Sil
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red));
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF264653)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24), 
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Aramıza Katıl",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF264653)),
              ),
              const SizedBox(height: 8),
              const Text(
                "Kayıt ol ve anında 20 İyilik Puanı kazan!",
                style: TextStyle(fontSize: 16, color: Color(0xFF2A9D8F), fontWeight: FontWeight.bold),
              ),
              
              const SizedBox(height: 30),
              
              // İsim
              _buildModernTextField(_n, "Ad Soyad", Icons.person_outline),
              const SizedBox(height: 15), 
              
              // E-posta
              _buildModernTextField(_e, "E-posta", Icons.email_outlined),
              const SizedBox(height: 15), 
              
              // Şifre
              _buildModernTextField(_p, "Şifre", Icons.lock_outline, isPassword: true),
              const SizedBox(height: 15),
              
              // Referans Kodu
              TextFormField(
                controller: _r,
                decoration: InputDecoration(
                  labelText: "Referans Kodu (Varsa)",
                  hintText: "Arkadaşının kodunu yapıştır",
                  prefixIcon: const Icon(Icons.card_giftcard, color: Colors.orange),
                  filled: true,
                  fillColor: Colors.orange.withValues(alpha: 0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.orange)),
                ),
              ),
              
              const SizedBox(height: 40),

              // Buton
              SizedBox(
                width: double.infinity, 
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF264653), 
                    foregroundColor: Colors.white, 
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ), 
                  onPressed: _loading ? null : _handleSignup, 
                  child: _loading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text("HESAP OLUŞTUR (+20 KP)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                )
              )
            ]
          ),
        )
      )
    );
  }

  // Yardımcı Widget: Modern Input
  Widget _buildModernTextField(TextEditingController controller, String label, IconData icon, {bool isPassword = false}) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      validator: (v) => v!.isEmpty ? "$label boş olamaz" : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF2A9D8F))),
      ),
    );
  }
}