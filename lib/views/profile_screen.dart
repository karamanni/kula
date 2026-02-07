import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'edit_profile_screen.dart';
import 'activity_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final u = auth.userModel;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Profilim"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ÜST BİLGİ KARTI
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(color: Colors.white),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: const Color(0xFF2A9D8F), // Teal rengi
                    child: Text(
                      u?.displayName?.substring(0, 1).toUpperCase() ?? "K",
                      style: const TextStyle(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    u?.displayName ?? "Misafir Kullanıcı", 
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "${u?.totalPoints ?? 0} İyilik Puanı",
                      style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            // AKTİVİTE BUTONU (DÜZELTİLEN KISIM)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2A9D8F),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                icon: const Icon(Icons.history),
                label: const Text("HESAP HAREKETLERİ VE GEÇMİŞ", style: TextStyle(fontWeight: FontWeight.bold)),
                // DÜZELTME: Doğru sayfaya (ActivityScreen) yönlendiriyor
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityScreen())),
              ),
            ),
            
            const SizedBox(height: 20),
            
            _buildInfoSection("İletişim Bilgileri", [
               _buildInfoTile(Icons.email, "E-posta", u?.email ?? "-"),
               _buildInfoTile(Icons.phone, "Telefon", u?.phoneNumber ?? "Girilmedi"),
               _buildInfoTile(Icons.location_on, "Adres", u?.address ?? "Girilmedi"),
            ]),

             _buildInfoSection("Kariyer & Yetenekler", [
               _buildInfoTile(Icons.work, "Meslek", u?.profession ?? "Girilmedi"),
               _buildInfoTile(Icons.star, "Beceriler", u?.skills.join(', ') ?? "Yok"),
            ]),
            
            const SizedBox(height: 30),
            
            TextButton(
              onPressed: () { 
                auth.signOut(); 
                // Çıkış yapınca ana ekrana (login'e) dön
                Navigator.of(context).popUntil((route) => route.isFirst);
              }, 
              child: const Text("Çıkış Yap", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Bilgi Başlıkları (Gri alanlar)
  Widget _buildInfoSection(String title, List<Widget> children) {
     return Container(
      width: double.infinity, margin: const EdgeInsets.only(top: 10), color: Colors.white,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 5), 
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey))
          ),
          ...children,
      ]),
    );
  }

  // Bilgi Satırları
  Widget _buildInfoTile(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF2A9D8F)),
        title: Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
        contentPadding: EdgeInsets.zero,
        dense: true,
      ),
    );
  }
}