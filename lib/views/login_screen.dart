import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart' as my_auth; 
import 'main_navigation_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

  // --- GÜNCELLENMİŞ GİRİŞ FONKSİYONU ---
  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        // 1. Önce normal giriş yapmayı dene
        await context.read<my_auth.AuthProvider>().signIn(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );

        if (!mounted) return;

        // 2. Firebase'den mevcut kullanıcıyı al
        final user = FirebaseAuth.instance.currentUser;

        if (user != null) {
          // 3. E-posta doğrulanmış mı kontrol et
          if (!user.emailVerified) {
            // --- DÜZELTME: ---
            // Hemen signOut YAPMIYORUZ. Önce kullanıcıyı içeride tutarak diyaloğu gösteriyoruz.
            // Böylece "Tekrar Gönder" butonu kullanıcıyı tanıyabilir.
            
            await _showVerificationDialog(user); // Diyalog kapanana kadar burada bekler
            
            // Diyalog kapandıktan (Tamam'a basıldıktan) sonra çıkış yaptırıyoruz
            if (mounted) {
              await context.read<my_auth.AuthProvider>().signOut();
              setState(() => _isLoading = false);
            }
          } else {
            // 4. Doğrulanmışsa Ana Sayfaya git
            if (mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
                (route) => false,
              );
            }
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Giriş Hatası: ${e.toString()}"), backgroundColor: Colors.red),
          );
          setState(() => _isLoading = false);
        }
      }
    }
  }

  // --- GÜNCELLENMİŞ DOĞRULAMA DİYALOĞU ---
  Future<void> _showVerificationDialog(User user) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text("E-posta Doğrulaması Gerekli"),
        content: const Text("Giriş yapabilmek için lütfen e-posta adresinize gelen doğrulama bağlantısına tıklayın."),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                // Kullanıcı hala login durumda olduğu için bu satır artık hata vermeyecek
                await user.sendEmailVerification();
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Doğrulama bağlantısı tekrar gönderildi."),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                debugPrint("E-posta Gönderme Hatası: $e"); 
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red), 
                  );
                }
              }
            },
            child: const Text("Tekrar Gönder"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx); // Diyaloğu kapatır, _login fonksiyonu kaldığı yerden (signOut'tan) devam eder.
            },
            child: const Text("Tamam"),
          ),
        ],
      ),
    );
  }

  // --- Google ile Giriş Fonksiyonu ---
  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      bool success = await context.read<my_auth.AuthProvider>().signInWithGoogle();
      if (success && mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Google Giriş Hatası: $e"), backgroundColor: Colors.red)
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- Parolamı Unuttum Fonksiyonu ---
  Future<void> _resetPassword() async {
    if (_emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen önce e-posta adresinizi girin.")),
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _emailController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Şifre sıfırlama bağlantısı e-postanıza gönderildi."), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: ${e.toString()}"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Giriş Yap"),
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF264653)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const Icon(Icons.lock_outline, size: 80, color: Color(0xFF2A9D8F)),
              const SizedBox(height: 20),
              const Text("Tekrar Hoş Geldin!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
              const SizedBox(height: 30),
              
              TextFormField(
                controller: _emailController,
                validator: (v) => v!.contains("@") ? null : "Geçerli e-posta girin",
                decoration: InputDecoration(
                  labelText: "E-Posta",
                  prefixIcon: const Icon(Icons.email, color: Colors.grey),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _passwordController,
                obscureText: true,
                validator: (v) => v!.length < 6 ? "Şifre en az 6 karakter olmalı" : null,
                decoration: InputDecoration(
                  labelText: "Şifre",
                  prefixIcon: const Icon(Icons.lock, color: Colors.grey),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _resetPassword,
                  child: const Text(
                    "Parolamı Unuttum?",
                    style: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              
              const SizedBox(height: 20), 

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () {
                    FocusScope.of(context).unfocus();
                    _login();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2A9D8F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text("GİRİŞ YAP", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),

              const SizedBox(height: 30),

              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text("VEYA", style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                  ),
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                ],
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _handleGoogleSignIn,
                  icon: const Icon(Icons.g_mobiledata, size: 36, color: Colors.red),
                  label: const Text(
                    "Google ile Giriş Yap", 
                    style: TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.bold)
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}