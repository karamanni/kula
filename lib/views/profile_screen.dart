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

    // Tema Renkleri
    final Color primaryColor = const Color(0xFF2A9D8F);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB), // Hafif gri zemin
      appBar: AppBar(
        title: const Text("Profilim", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF264653))),
        backgroundColor: const Color(0xFFF9FAFB),
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Color(0xFF264653)),
            onPressed: () {
              // Ayarlar sayfasına yönlendirme (İleride yapılabilir)
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          children: [
            // 1. PROFİL BAŞLIĞI (Avatar ve İsim)
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4), // Beyaz çerçeve payı
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        // HATA ÇÖZÜMÜ: profileImageUrl kontrolünü kaldırdık.
                        // Sadece ismin baş harfini gösteriyoruz.
                        child: CircleAvatar(
                          radius: 50,
                           backgroundColor: primaryColor.withValues(alpha: 0.1),
                          child: Text(
                            u?.displayName != null && u!.displayName!.isNotEmpty
                                ? u.displayName!.substring(0, 1).toUpperCase() 
                                : "M",
                            style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: primaryColor),
                          ),
                        ),
                      ),
                      // Edit Butonu (Avatarın üzerinde)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.grey.shade200),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 5)],
                            ),
                            child: Icon(Icons.edit, size: 16, color: primaryColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    u?.displayName ?? "Misafir Kullanıcı",
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF264653)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    u?.email ?? "",
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 2. İSTATİSTİK KARTI (Dashboard)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 15, offset: const Offset(0, 5))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem("Puan", "${u?.totalPoints ?? 0}", Icons.stars, Colors.orange),
                  _buildVerticalDivider(),
                  _buildStatItem("Yardım", "12", Icons.handshake, primaryColor), // Veritabanından çekilebilir
                  _buildVerticalDivider(),
                  _buildStatItem("Derece", u != null ? u.rating.toStringAsFixed(1) : "0.0", Icons.star, Colors.purple),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 3. MENÜ LİSTESİ (Ayarlar ve Hareketler)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text("Hesap", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
            ),
            const SizedBox(height: 10),
            
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Column(
                children: [
                  _buildMenuTile(
                    icon: Icons.person_outline, 
                    title: "Kişisel Bilgiler", 
                    subtitle: "Ad, Soyad, Telefon",
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                  ),
                  _buildDivider(),
                  _buildMenuTile(
                    icon: Icons.history, 
                    title: "Hesap Hareketleri", 
                    subtitle: "Geçmiş ilanlar ve başvurular",
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityScreen())),
                  ),
                  _buildDivider(),
                  _buildMenuTile(
                    icon: Icons.location_on_outlined, 
                    title: "Kayıtlı Adreslerim", 
                    subtitle: u?.address ?? "Adres girilmedi",
                    onTap: () {}, // Adres ekranı eklenebilir
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            
            // 4. DİĞER (Destek & Çıkış)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Column(
                children: [
                  _buildMenuTile(
                    icon: Icons.help_outline, 
                    title: "Yardım ve Destek", 
                    onTap: () {},
                  ),
                  _buildDivider(),
                  _buildMenuTile(
                    icon: Icons.logout, 
                    title: "Çıkış Yap", 
                    color: Colors.red,
                    iconColor: Colors.red.withValues(alpha: 0.1),
                    iconDataColor: Colors.red,
                    onTap: () {
                      auth.signOut();
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
            Text("Kula v1.0.0", style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // YARDIMCI WIDGETLAR

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF264653))),
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(height: 40, width: 1, color: Colors.grey.shade200);
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: Colors.grey.shade100, indent: 60, endIndent: 20);
  }

  Widget _buildMenuTile({
    required IconData icon, 
    required String title, 
    String? subtitle, 
    required VoidCallback onTap,
    Color color = const Color(0xFF264653),
    Color? iconColor,
    Color? iconDataColor,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor ?? Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconDataColor ?? const Color(0xFF2A9D8F), size: 22),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
      subtitle: subtitle != null ? Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)) : null,
      trailing: Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey.shade400),
    );
  }
}