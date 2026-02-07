import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider_plus/carousel_slider_plus.dart';
import '../providers/listing_provider.dart';
import '../providers/auth_provider.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';
import 'all_listings_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';
import 'create_listing_screen.dart'; // Dosya ismine dikkat et

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Provider'dan ilanları çekiyoruz (Eğer Provider kullanmıyorsan burayı StreamBuilder ile değiştirebiliriz ama yapın böyleyse kalsın)
    // NOT: Eğer Provider yerine doğrudan veritabanından çekiyorsak aşağıyı ona göre düzenleriz.
    // Şimdilik mevcut yapını koruyarak düzeltiyorum:
    
    final listings = context.watch<ListingProvider>().listings;
    final auth = context.watch<AuthProvider>();

    // DÜZELTME BURADA: .requesting yerine .request yaptık
    final offers = listings.where((l) => l.type == ListingType.offering && l.status == ListingStatus.open).take(5).toList();
    final requests = listings.where((l) => l.type == ListingType.request && l.status == ListingStatus.open).take(5).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("YARDIMSEVER", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (auth.isAuthenticated)
            IconButton(
              icon: const Icon(Icons.person_outline, color: Colors.green),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
            )
          else
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              child: const Text("Giriş", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SLIDER KISMI
            CarouselSlider(
              options: CarouselOptions(height: 180.0, autoPlay: true, enlargeCenterPage: true),
              items: [
                _sliderCard("İyilik Yap", "İhtiyacı olanlara el uzat.", Colors.green, Icons.volunteer_activism),
                _sliderCard("Yardım İste", "Zor zamanlarında destek bul.", Colors.orange, Icons.handshake),
              ],
            ),
            const SizedBox(height: 20),

            // BUTONLAR
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _actionButton(context, "İlan Ver", Icons.add_circle, Colors.blue, auth),
                  _actionButton(context, "Tüm İlanlar", Icons.list, Colors.purple, auth, target: const AllListingsScreen()),
                ],
              ),
            ),
            
            const SizedBox(height: 20),

            // LİSTELER
            _sectionHeader("Son Teklifler"),
            _horizontalList(context, offers),

            _sectionHeader("Son İstekler"),
            _horizontalList(context, requests),
            
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  Widget _horizontalList(BuildContext context, List<ListingModel> items) {
    if (items.isEmpty) return const Padding(padding: EdgeInsets.only(left: 20), child: Text("Henüz ilan yok.", style: TextStyle(color: Colors.grey)));
    return SizedBox(
      height: 140,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        itemCount: items.length,
        itemBuilder: (c, i) => SizedBox(width: 160, child: _miniListingCard(context, items[i])),
      ),
    );
  }

  Widget _sliderCard(String t, String d, Color c, IconData i) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(15)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(i, size: 50, color: Colors.white),
          const SizedBox(height: 10),
          Text(t, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          Text(d, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _actionButton(BuildContext context, String title, IconData icon, Color color, AuthProvider auth, {Widget? target}) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => target ?? (auth.isAuthenticated ? const CreateListingScreen() : const LoginScreen()))),
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 5),
            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _miniListingCard(BuildContext context, ListingModel l) {
    return Card(
      elevation: 0,
      color: Colors.grey[50],
      margin: const EdgeInsets.symmetric(horizontal: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: Colors.grey[200]!)),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(l.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 5),
              Text("${l.points} KP", style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}