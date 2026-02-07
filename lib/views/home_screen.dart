import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider_plus/carousel_slider_plus.dart'; // Eğer bu paket yoksa pubspec.yaml'a ekle veya hata verirse aşağıda düzelteceğim
import '../providers/auth_provider.dart';
import '../providers/listing_provider.dart'; // İlanları çekmek için gerekli
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Kullanıcı bilgisini al
    final user = context.watch<AuthProvider>().userModel;
    final userName = user?.displayName?.split(' ')[0] ?? "Misafir";

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB), // Hafif gri arka plan
      body: CustomScrollView(
        slivers: [
          // 1. MODERN APP BAR (Aşağı kayınca küçülen başlık)
          SliverAppBar.large(
            title: Text(
              'Merhaba, $userName 👋',
              style: const TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.bold),
            ),
            backgroundColor: const Color(0xFFF9FAFB),
            surfaceTintColor: Colors.white,
            actions: [
              // Bildirim İkonu
              Container(
                margin: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: IconButton(
                  icon: const Icon(Icons.notifications_outlined, color: Color(0xFF264653)),
                  onPressed: () {},
                ),
              ),
            ],
          ),

          // 2. ARAMA ÇUBUĞU
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'İhtiyacın olanı ara...',
                  hintStyle: TextStyle(color: Colors.grey.shade500),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF2A9D8F)),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFF2A9D8F), width: 1.5),
                  ),
                ),
              ),
            ),
          ),

          // 3. KAMPANYA / DUYURU SLIDER (Carousel)
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    "Günün Öne Çıkanları",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF264653),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                CarouselSlider(
                  options: CarouselOptions(
                    height: 160.0,
                    autoPlay: true,
                    enlargeCenterPage: true,
                    viewportFraction: 0.9,
                    aspectRatio: 16/9,
                    autoPlayCurve: Curves.fastOutSlowIn,
                  ),
                  items: [
                    _buildPromoCard("Puan Kazan!", "Her iyilik sana puan döner.", const Color(0xFF2A9D8F), Icons.stars),
                    _buildPromoCard("Güvenli Topluluk", "Referans sistemiyle güvendesin.", const Color(0xFFE76F51), Icons.security),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),

          // 4. "EN YENİ İLANLAR" BAŞLIĞI
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "En Yeni İlanlar",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF264653),
                    ),
                  ),
                  TextButton(
                    onPressed: () {}, // Tümünü gör sayfasına git
                    child: const Text("Tümünü Gör", style: TextStyle(color: Color(0xFF2A9D8F))),
                  ),
                ],
              ),
            ),
          ),

          // 5. İLAN LİSTESİ (Dinamik ve Modern)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: Consumer<ListingProvider>(
              builder: (context, listingProvider, child) {
                // Eğer ilan yoksa boş durumu göster
                if (listingProvider.listings.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Text("Henüz hiç ilan yok. İlk ilanı sen ver!"),
                      ),
                    ),
                  );
                }
                
                // İlanları listele
                // 5. İLAN LİSTESİ (DÜZELTİLMİŞ HALİ)
                // 5. İLAN LİSTESİ KISMI (home_screen.dart içinde ilgili yeri bununla değiştir)
return SliverList(
  delegate: SliverChildBuilderDelegate(
    (context, index) {
      final listing = listingProvider.listings[index];
      
      // Artık sadece 'listing' veriyoruz, gerisini kart kendi hallediyor.
      return ModernListingCard(listing: listing);
    },
    childCount: listingProvider.listings.length,
  ),
);
              },
            ),
          ),
          
          // En alta biraz boşluk
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  // Yardımcı Metot: Promosyon Kartı
  Widget _buildPromoCard(String title, String subtitle, Color color, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 50),
        ],
      ),
    );
  }
}

// --- MODERN İLAN KARTI WIDGET'I ---
// --- MODERN İLAN KARTI WIDGET'I (GÜNCELLENDİ) ---
class ModernListingCard extends StatelessWidget {
  final ListingModel listing; // Artık tüm ilanı alıyor

  const ModernListingCard({
    super.key,
    required this.listing,
  });

  @override
  Widget build(BuildContext context) {
    // Kategori metnini burada belirliyoruz
    final String badgeText = listing.type == ListingType.request ? "ARIYOR" : "VERİYOR";
    final Color badgeColor = listing.type == ListingType.request ? const Color(0xFFE76F51) : const Color(0xFF2A9D8F);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Resim Alanı
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Container(
              height: 180,
              width: double.infinity,
              color: Colors.grey.shade200,
              child: listing.imageUrls.isNotEmpty
                  ? Image.network(listing.imageUrls.first, fit: BoxFit.cover)
                  : Icon(Icons.image_not_supported_outlined, size: 50, color: Colors.grey.shade400),
            ),
          ),
          
          // 2. İçerik Alanı
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kategori Etiketi
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 10, 
                      fontWeight: FontWeight.bold, 
                      color: badgeColor
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                
                // Başlık
                Text(
                  listing.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18, 
                    fontWeight: FontWeight.bold, 
                    color: Color(0xFF264653)
                  ),
                ),
                
                // Açıklama
                const SizedBox(height: 4),
                Text(
                  listing.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                
                // Alt Bilgi ve İNCELE Butonu
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 16, color: Colors.grey.shade400),
                        const SizedBox(width: 4),
                        Text(
                          "2 km uzaklıkta", // Burası ileride dinamik hesaplanabilir
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                        ),
                      ],
                    ),
                    
                    // --- TIKLANABİLİR İNCELE BUTONU ---
                    GestureDetector(
                      onTap: () {
                        // Artık 'listing' değişkeni elimizde olduğu için hata vermez
                        Navigator.push(
                          context, 
                          MaterialPageRoute(
                            builder: (context) => ListingDetailScreen(listing: listing),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        color: Colors.transparent, // Tıklama alanını garantilemek için
                        child: Text(
                          "İNCELE",
                          style: TextStyle(
                            color: Theme.of(context).primaryColor, 
                            fontWeight: FontWeight.w900, 
                            fontSize: 12
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}