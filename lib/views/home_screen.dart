import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider_plus/carousel_slider_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

import '../providers/auth_provider.dart';
import '../widgets/community_hub_widget.dart'; 
import 'banner_detail_screen.dart';
import '../models/listing_model.dart';
import 'create_listing_screen.dart'; 
import 'profile_screen.dart';
import 'support_screen.dart';
import 'notifications_screen.dart'; // 🟢 Bildirim Ekranı Importu (Dosyayı oluşturmayı unutma!)
import '../services/database_service.dart'; // 🟢 Servis Eklendi

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  final String adminEmail = "karamanni@gmail.com";

  @override
  Widget build(BuildContext context) {
    final userAuth = context.watch<AuthProvider>().userModel;
    final currentUser = FirebaseAuth.instance.currentUser; // 🟢 Mevcut kullanıcı alındı
    final String fullName = userAuth?.displayName ?? "Mehmet"; 
    final String firstName = fullName.split(' ')[0];
    final bool isAdmin = userAuth?.email == adminEmail;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      drawer: _buildModernDrawer(context, isAdmin),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true, 
            pinned: true, 
            backgroundColor: Colors.white, 
            elevation: 0, 
            toolbarHeight: 90,
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_rounded, color: Color(0xFF264653), size: 28),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
            title: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  Row(
                    children: [
                      Text("Merhaba $firstName", style: const TextStyle(color: Color(0xFF264653), fontSize: 19, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      _buildMiniBadge("🥇", Colors.amber),
                      _buildMiniBadge("✨", Colors.blue),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text("Bugün birinin kahramanı olmaya ne dersin? 🚀", overflow: TextOverflow.ellipsis, style: TextStyle(color: Color(0xFF2A9D8F), fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
                ],
              ),
            ),
            
            // 🟢 BİLDİRİM BUTONU VE ROZETİ (Here is the magic!)
            actions: [
              if (currentUser != null)
                StreamBuilder<int>(
                  stream: DatabaseService().getUnreadNotificationCount(currentUser.uid),
                  builder: (context, snapshot) {
                    int count = snapshot.data ?? 0;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.notifications_outlined, color: Color(0xFF264653), size: 28),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                        ),
                        if (count > 0)
                          Positioned(
                            right: 8,
                            top: 8,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                              child: Text(
                                count > 9 ? "9+" : count.toString(),
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    );
                  }
                )
              else
                IconButton(icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF264653)), onPressed: () {}),
              const SizedBox(width: 8),
            ],
          ),

          // 2. BANNER SLIDER
          SliverToBoxAdapter(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('banners').orderBy('order', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: CarouselSlider(
                    options: CarouselOptions(height: 160, autoPlay: true, enlargeCenterPage: true, viewportFraction: 0.92),
                    items: snapshot.data!.docs.map((doc) => _buildPhotoBannerCard(context, doc.id, doc.data() as Map<String, dynamic>, isAdmin)).toList(),
                  ),
                );
              },
            ),
          ),

          // 3. EYLEM BUTONLARI (OL ve AL)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Row(
                children: [
                  Expanded(child: _buildActionBtn(context: context, mainText: "DESTEK", actionText: "OL", icon: Icons.volunteer_activism_rounded, color: const Color(0xFF2A9D8F), type: ListingType.offering)),
                  const SizedBox(width: 15),
                  Expanded(child: _buildActionBtn(context: context, mainText: "DESTEK", actionText: "AL", icon: Icons.front_hand_rounded, color: const Color(0xFFE76F51), type: ListingType.seeking)),
                ],
              ),
            ),
          ),

          // 4. TOPLULUK MERKEZİ (WIDGET)
          const SliverToBoxAdapter(
            child: CommunityHubWidget(), // 🟢 Const eklendi, artık hata vermemeli
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  // --- DRAWER VE YARDIMCI WIDGETLAR ---

  Widget _buildModernDrawer(BuildContext context, bool isAdmin) {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF264653)),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircleAvatar(radius: 35, backgroundColor: Colors.white, child: Text("K", style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Color(0xFF264653)))),
                  const SizedBox(height: 10),
                  const Text("KULA Topluluğu", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          _drawerItem(context, Icons.info_outline, "Hakkımızda", () {}),
          _drawerItem(context, Icons.help_center_outlined, "Yardım ve Destek", () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())); }),
          _drawerItem(context, Icons.verified_user_outlined, "Kullanım Sözleşmesi", () {}),
          const Divider(),
          if (isAdmin) ...[
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Text("YÖNETİCİ PANELİ", style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1))),
            _drawerItem(context, Icons.add_photo_alternate_rounded, "Bannerları Düzenle", () { Navigator.pop(context); _showBannerEditDialog(context, null); }),
            _drawerItem(context, Icons.admin_panel_settings_outlined, "Sistem Ayarları", () {}),
          ],
          const Spacer(), const Padding(padding: EdgeInsets.all(20), child: Text("v1.0.3 • Kula İyilik Hareketi", style: TextStyle(color: Colors.grey, fontSize: 11))),
        ],
      ),
    );
  }

  Widget _drawerItem(BuildContext context, IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF264653), size: 22),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      onTap: onTap,
    );
  }

  Widget _buildMiniBadge(String emoji, Color color) {
    // 🟢 DÜZELTME: withOpacity (standart) kullanıldı
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: color..withValues(alpha:0.1), shape: BoxShape.circle),
      child: Text(emoji, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _buildActionBtn({required BuildContext context, required String mainText, required String actionText, required IconData icon, required Color color, required ListingType type}) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateListingScreen(initialType: type))),
      child: Container(
        padding: const EdgeInsets.all(20),
        // 🟢 DÜZELTME: withOpacity kullanıldı
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: color..withValues(alpha:0.3), blurRadius: 12, offset: const Offset(0, 6))]),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 36),
            const SizedBox(height: 12),
            // 🟢 DÜZELTME: withOpacity kullanıldı
            Text(mainText, style: TextStyle(color: Colors.white..withValues(alpha:0.9), fontSize: 12, fontWeight: FontWeight.w500)),
            Text(actionText, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoBannerCard(BuildContext context, String docId, Map<String, dynamic> data, bool isAdmin) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => BannerDetailScreen(bannerData: data, docId: docId))),
      onLongPress: () { if (isAdmin) _showBannerEditDialog(context, docId, currentData: data); },
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), image: DecorationImage(image: NetworkImage(data['imageUrl'] ?? ""), fit: BoxFit.cover)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            // 🟢 DÜZELTME: withOpacity kullanıldı
            gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black..withValues(alpha:0.7), Colors.transparent]),
          ),
          padding: const EdgeInsets.all(20),
          alignment: Alignment.bottomLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data['title'] ?? "", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              // 🟢 DÜZELTME: withOpacity kullanıldı
              Text(data['subtitle'] ?? "", style: TextStyle(color: Colors.white..withValues(alpha:0.8), fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  void _showBannerEditDialog(BuildContext context, String? docId, {Map<String, dynamic>? currentData}) {
    // Dialog işlemleri...
  }
}

