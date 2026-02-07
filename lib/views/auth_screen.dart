import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/user_model.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLogin = true; // Giriş mi yoksa Kayıt mı modu?

  Future<void> _submit() async {
    try {
      if (_isLogin) {
        // GİRİŞ YAP
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      } else {
        // KAYIT OL
        UserCredential res = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        
        // Firebase Auth'a kaydedince, bizim 'users' koleksiyonuna da profil oluşturuyoruz
        final newUser = UserModel(
          uid: res.user!.uid,
          displayName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          totalPoints: 50, // Hoş geldin puanı
          rating: 5.0,
          totalRatings: 0,
        );
        await DatabaseService().createUser(newUser);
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
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.volunteer_activism, size: 80, color: Color(0xFF2A9D8F)),
              const SizedBox(height: 16),
              const Text("YARDIMSEVER", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF2A9D8F))),
              const Text("İyilik Paylaştıkça Çoğalır", style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 48),
              if (!_isLogin) 
                _buildTextField(_nameController, "Ad Soyad", Icons.person),
              const SizedBox(height: 16),
              _buildTextField(_emailController, "E-posta", Icons.email),
              const SizedBox(height: 16),
              _buildTextField(_passwordController, "Şifre", Icons.lock, isObscure: true),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(_isLogin ? "GİRİŞ YAP" : "KAYIT OL"),
              ),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(_isLogin ? "Hesabın yok mu? Kayıt Ol" : "Zaten üye misin? Giriş Yap"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isObscure = false}) {
    return TextField(
      controller: controller,
      obscureText: isObscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF2A9D8F)),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}