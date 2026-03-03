import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider_plus/carousel_slider_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart'; 
import 'dart:io'; 

import '../providers/auth_provider.dart';
import '../widgets/community_hub_widget.dart'; 
import 'banner_detail_screen.dart';
import 'profile_screen.dart';
import 'support_screen.dart';
import 'notifications_screen.dart'; 
import 'kula_guide_screen.dart';
import '../services/database_service.dart';
import 'pre_listing_screen.dart'; 

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  final String adminEmail = "karamanni@gmail.com";

  @override
  Widget build(BuildContext context) {
    final userAuth = context.watch<AuthProvider>().userModel;
    final String fullName = userAuth?.displayName ?? "Mehmet"; 
    final String firstName = fullName.split(' ')[0];
    final bool isAdmin = userAuth?.email == adminEmail;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      drawer: _buildModernDrawer(context, isAdmin),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // --- 1. ÜST BAR (APP BAR) ---
          SliverAppBar(
            floating: true, pinned: true, backgroundColor: Colors.white, elevation: 0, toolbarHeight: 80,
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
                      Flexible(child: Text("Merhaba $firstName", style: const TextStyle(color: Color(0xFF264653), fontSize: 18, fontWeight: FontWeight.bold))),
                      const SizedBox(width: 6),
                      _buildMiniBadge("🥇", Colors.amber),
                    ],
                  ),
                  const Text("Bugün birinin kahramanı ol! 🚀", style: TextStyle(color: Color(0xFF2A9D8F), fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            actions: [
               IconButton(icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF264653)), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
               const SizedBox(width: 8),
            ],
          ),

          // --- 2. ADMIN PANELİ (SADECE ADMİNLER) ---
          if (isAdmin)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.black87, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () => _showBannerEditDialog(context, null),
                  icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
                  label: const Text("BANNER YÖNETİMİ", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ),

          // --- 3. BANNER SLIDER ---
          SliverToBoxAdapter(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('banners').orderBy('order', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 15),
                  child: CarouselSlider(
                    options: CarouselOptions(height: 150, autoPlay: true, enlargeCenterPage: true, viewportFraction: 0.88),
                    items: snapshot.data!.docs.map((doc) => _buildPhotoBannerCard(context, doc.id, doc.data() as Map<String, dynamic>, isAdmin)).toList(),
                  ),
                );
              },
            ),
          ),

          // --- 4. 🚀 YENİ NÖRO-TASARIM İLAN EKLEME ALANI ---
          // ... (Önceki importlar aynı kalacak)

          // --- 4. 🚀 YENİ NÖRO-TASARIM BUTON (PreListingScreen İle Aynı) ---
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  // Üst Oval Rozet
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF264653).withOpacity(0.05),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      "İyilik Döngüsünü Başlat",
                      style: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 0.5),
                    ),
                  ),
                  const SizedBox(height: 30),
                  // Merkez Kamera Butonu (Tıpatıp aynı tasarım)
                  GestureDetector(
                    onTap: () {
                      // Sayfaya giderken otomatik kamera açılması için parametre gönderebiliriz
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const PreListingScreen(autoStartCamera: true)));
                    },
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2A9D8F).withOpacity(0.2),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                        border: Border.all(color: const Color(0xFF2A9D8F).withOpacity(0.1), width: 8),
                      ),
                      child: const Icon(Icons.camera_alt_rounded, size: 50, color: Color(0xFF2A9D8F)),
                    ),
                  ),
                ],
              ),
            ),
          ),
// ... (Geri kalanı aynı)
          

          // --- 5. TOPLULUK MERKEZİ ---
          const SliverToBoxAdapter(
            child: CommunityHubWidget(),
          ),

          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
    );
  }

  // --- YARDIMCI METODLAR ---

  Widget _buildModernDrawer(BuildContext context, bool isAdmin) {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFF264653)),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(radius: 30, backgroundColor: Colors.white, child: Text("K", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF264653)))),
                  SizedBox(height: 10),
                  Text("KULA Topluluğu", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          _drawerItem(context, Icons.menu_book_rounded, "Kula Rehberi", () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const KulaGuideScreen())); }), 
          _drawerItem(context, Icons.help_center_outlined, "Yardım ve Destek", () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())); }),
          const Divider(),
          if (isAdmin)
            _drawerItem(context, Icons.settings_suggest_rounded, "Banner Ayarları", () { Navigator.pop(context); _showBannerEditDialog(context, null); }),
          const Spacer(),
          const Padding(padding: EdgeInsets.all(20), child: Text("v1.0.3 • Kula", style: TextStyle(color: Colors.grey, fontSize: 11))),
        ],
      ),
    );
  }

  Widget _drawerItem(BuildContext context, IconData icon, String title, VoidCallback onTap) {
    return ListTile(leading: Icon(icon, color: const Color(0xFF264653), size: 22), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)), onTap: onTap);
  }

  Widget _buildMiniBadge(String emoji, Color color) {
    return Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: color.withValues(alpha:0.1), shape: BoxShape.circle), child: Text(emoji, style: const TextStyle(fontSize: 12)));
  }

  Widget _buildPhotoBannerCard(BuildContext context, String docId, Map<String, dynamic> data, bool isAdmin) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => BannerDetailScreen(bannerData: data, docId: docId))),
      onLongPress: () { if (isAdmin) _showBannerEditDialog(context, docId, currentData: data); },
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), image: DecorationImage(image: NetworkImage(data['imageUrl'] ?? ""), fit: BoxFit.cover)),
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black.withValues(alpha:0.6), Colors.transparent])),
          padding: const EdgeInsets.all(15),
          alignment: Alignment.bottomLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data['title'] ?? "", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              Text(data['subtitle'] ?? "", style: TextStyle(color: Colors.white.withValues(alpha:0.8), fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  void _showBannerEditDialog(BuildContext context, String? docId, {Map<String, dynamic>? currentData}) {
    final titleCtrl = TextEditingController(text: currentData?['title']);
    final subCtrl = TextEditingController(text: currentData?['subtitle']);
    final descCtrl = TextEditingController(text: currentData?['description']);
    final orderCtrl = TextEditingController(text: (currentData?['order'] ?? 0).toString());
    File? selectedImage;
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(docId == null ? "Yeni Banner" : "Banner Düzenle"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () async {
                      final XFile? pick = await ImagePicker().pickImage(source: ImageSource.gallery);
                      if (pick != null) setState(() => selectedImage = File(pick.path));
                    },
                    child: Container(
                      height: 100, width: double.infinity,
                      decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(12)),
                      child: selectedImage != null 
                        ? Image.file(selectedImage!, fit: BoxFit.cover)
                        : (currentData?['imageUrl'] != null ? Image.network(currentData!['imageUrl'], fit: BoxFit.cover) : const Icon(Icons.add_a_photo, color: Colors.grey)),
                    ),
                  ),
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: "Başlık")),
                  TextField(controller: subCtrl, decoration: const InputDecoration(labelText: "Alt Başlık")),
                  TextField(controller: orderCtrl, decoration: const InputDecoration(labelText: "Sıra"), keyboardType: TextInputType.number),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal")),
              ElevatedButton(
                onPressed: isLoading ? null : () async {
                  setState(() => isLoading = true);
                  try {
                    String? imageUrl = currentData?['imageUrl'];
                    if (selectedImage != null) imageUrl = await DatabaseService().uploadBannerImage(selectedImage!);
                    final data = {'title': titleCtrl.text, 'subtitle': subCtrl.text, 'description': descCtrl.text, 'order': int.tryParse(orderCtrl.text) ?? 0, 'imageUrl': imageUrl, 'createdAt': FieldValue.serverTimestamp()};
                    if (docId == null) {
                      await FirebaseFirestore.instance.collection('banners').add(data);
                    } else {
                      await FirebaseFirestore.instance.collection('banners').doc(docId).update(data);
                    }
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) { debugPrint("Hata: $e"); }
                },
                child: isLoading ? const CircularProgressIndicator() : const Text("Kaydet"),
              ),
            ],
          );
        }
      ),
    );
  }
}