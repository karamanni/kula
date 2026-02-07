import 'package:flutter/material.dart';
// BU İKİ IMPORT ÇOK ÖNEMLİ:
import 'login_screen.dart';   // Gerçek Giriş Sayfası
import 'signup_screen.dart';  // Gerçek Kayıt Sayfası (Referanslı olan)

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo veya İkon
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A9D8F).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.volunteer_activism,
                  size: 80,
                  color: Color(0xFF2A9D8F),
                ),
              ),
              const SizedBox(height: 40),
              
              // Başlık
              const Text(
                "Kula'ya Hoş Geldin",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF264653),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Yardımlaşmanın ve dayanışmanın\nyeni adresi.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                  height: 1.5,
                ),
              ),
              
              const SizedBox(height: 60),

              // Giriş Yap Butonu
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    // Login sayfasına git
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2A9D8F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("Giriş Yap", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              
              const SizedBox(height: 16),

              // Kayıt Ol Butonu
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: () {
                    // Register (Signup) sayfasına git
                    // BURASI ÖNEMLİ: SignupScreen'i çağırıyoruz
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupScreen()));
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF264653),
                    side: const BorderSide(color: Color(0xFF264653)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("Kayıt Ol", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// DİKKAT: Orijinal kodun altındaki "class LoginScreen..." ve "class RegisterScreen..."
// kısımlarını TAMAMEN SİLDİM. Çünkü artık gerçek dosyaları kullanıyoruz.