import 'package:flutter/material.dart';
import 'package:carousel_slider_plus/carousel_slider_plus.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Kullanıcı verisini çekiyoruz (Adı, Puanı vb.)
    final user = context.watch<AuthProvider>().userModel;
    final userName = user?.displayName?.split(' ')[0] ?? "Misafir"; // Sadece ilk ismini al

    return Scaffold(
      // AppBar'ı kaldırdık çünkü modern tasarımda özel başlık kullanacağız
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. MODERN BAŞLIK (Selamlama Alanı)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Merhaba, $userName 👋",
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF264653)),
                      ),
                      const Text(
                        "Bugün kime iyilik yapacaksın?",
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    ],
                  ),
                  // Profil Avatarı
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE9C46A), width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFF2A9D8F),
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : "M",
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),

              // 2. TANITIM KARTI (Carousel - Slider)
              CarouselSlider(
                options: CarouselOptions(
                  height: 160,
                  autoPlay: true,
                  viewportFraction: 1.0, // Kartın tam genişlikte olması için
                  enlargeCenterPage: false,
                ),
                items: [
                  _promoCard("Puan Kazan!", "Her iyilik sana KP olarak döner.", Icons.stars, const Color(0xFF2A9D8F)),
                  _promoCard("Güvenli Topluluk", "Referans sistemiyle güvendesin.", Icons.security, const Color(0xFFE76F51)),
                ],
              ),
              const SizedBox(height: 25),

              // 3. İSTATİSTİK ÖZETİ (Dashboard) - YENİ ÖZELLİK
              const Text("Durum Özeti", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
              const SizedBox(height: 15),
              Row(
                children: [
                  // Puan Kartı
                  Expanded(
                    child: _statCard(
                      user?.totalPoints.toString() ?? "0", 
                      "Puanım", 
                      Icons.flash_on, 
                      Colors.amber
                    )
                  ),
                  const SizedBox(width: 15),
                  // Yıldız Kartı
                  Expanded(
                    child: _statCard(
                      user != null ? user.rating.toStringAsFixed(1) : "0.0", 
                      "Ort. Puan", 
                      Icons.star, 
                      Colors.purple
                    )
                  ),
                ],
              ),
              
              const SizedBox(height: 30),

              // 4. NASIL ÇALIŞIR? (Modern Liste)
              const Text("Nasıl Çalışır?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
              const SizedBox(height: 15),
              
              _stepTile("1", "İlanı Keşfet", "Haritadan veya listeden sana uygun ilanı bul.", Icons.map),
              _stepTile("2", "İletişime Geç", "Uygulama üzerinden güvenle mesajlaş.", Icons.chat_bubble_outline),
              _stepTile("3", "İyiliği Tamamla", "İşlem bitince puanın hesabına yatsın.", Icons.check_circle_outline),
              
              const SizedBox(height: 20), // Alt boşluk
            ],
          ),
        ),
      ),
    );
  }

  // YARDIMCI WIDGETLAR (Tasarımı Temiz Tutan Parçalar)

  // 1. Renkli Slider Kartı
  Widget _promoCard(String title, String subtitle, IconData icon, Color color) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 5),
                Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 14)),
              ],
            ),
          ),
          Icon(icon, color: Colors.white.withValues(alpha: 0.8), size: 60),
        ],
      ),
    );
  }

  // 2. Küçük İstatistik Kutucuğu
  Widget _statCard(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  // 3. Adım Adım Liste Kartı
  Widget _stepTile(String step, String title, String subtitle, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A9D8F).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF2A9D8F), size: 24),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF264653))),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}