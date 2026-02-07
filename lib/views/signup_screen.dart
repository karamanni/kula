import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/database_service.dart';
import '../models/user_model.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _n = TextEditingController(); // Ad Soyad
  final _e = TextEditingController(); // E-posta
  final _p = TextEditingController(); // Şifre
  final _r = TextEditingController(); // Referans Kodu (Yeni Eklendi)
  bool _loading = false;

  Future<void> _handleSignup() async {
    if (_n.text.isEmpty || _e.text.isEmpty || _p.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen tüm alanları doldurun!")),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      // 1. AuthProvider üzerinden Firebase Auth kaydını yap
      // Bu metodun Firebase Auth üzerinde kullanıcıyı oluşturduğunu varsayıyoruz.
      final authProvider = context.read<AuthProvider>();
      await authProvider.signUpWithInfo(_e.text, _p.text, _n.text);
      
      // Kayıt başarılı olduysa mevcut kullanıcıyı al
      final currentUser = authProvider.user;

      if (currentUser != null) {
        // 2. Yeni Kullanıcı Modelini Hazırla (20 Puan Başlangıç Ödülü)
        final newUser = UserModel(
          uid: currentUser.uid,
          email: _e.text.trim(),
          displayName: _n.text.trim(),
          totalPoints: 20, // İLK ÜYELİK HEDİYESİ
          isProfileComplete: true, // Ad Soyad girildiği için true yapıyoruz
          referredBy: _r.text.isNotEmpty ? _r.text.trim() : null,
        );

        // 3. Veritabanında (Firestore) kullanıcı dokümanını oluştur
        await DatabaseService().createUser(newUser);

        // 4. REFERANS SİSTEMİ: Eğer geçerli bir kod girildiyse referans sahibine ödül ver
        if (_r.text.isNotEmpty) {
          await DatabaseService().rewardReferrer(_r.text.trim(), 20); // Referans olana +20 Puan
        }
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Kayıt Ol")),
      body: _loading 
          ? const Center(child: CircularProgressIndicator()) 
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16), 
              child: Column(
                children: [
                  const Icon(Icons.volunteer_activism, size: 60, color: Colors.green),
                  const SizedBox(height: 10),
                  const Text(
                    "Katıl ve 20 İyilik Puanı Kazan!",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                  ),
                  const SizedBox(height: 25),
                  TextField(controller: _n, decoration: const InputDecoration(labelText: "Ad Soyad", border: OutlineInputBorder(), prefixIcon: Icon(Icons.person))),
                  const SizedBox(height: 15), 
                  TextField(controller: _e, decoration: const InputDecoration(labelText: "E-posta", border: OutlineInputBorder(), prefixIcon: Icon(Icons.email))),
                  const SizedBox(height: 15), 
                  TextField(controller: _p, decoration: const InputDecoration(labelText: "Şifre", border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)), obscureText: true),
                  const SizedBox(height: 15),
                  
                  // YENİ: REFERANS KODU GİRİŞ ALANI
                  TextField(
                    controller: _r, 
                    decoration: const InputDecoration(
                      labelText: "Referans Kodu (Opsiyonel)", 
                      hintText: "Arkadaşınızın kodunu yapıştırın",
                      border: OutlineInputBorder(), 
                      prefixIcon: Icon(Icons.card_giftcard, color: Colors.orange)
                    )
                  ),
                  
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity, 
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green, 
                        foregroundColor: Colors.white, 
                        padding: const EdgeInsets.all(15)
                      ), 
                      onPressed: _handleSignup, 
                      child: const Text("HESABIMI OLUŞTUR VE PUANLARI AL")
                    )
                  )
                ]
              )
            )
    );
  }
}