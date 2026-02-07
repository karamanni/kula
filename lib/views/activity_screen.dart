import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/database_service.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? "";

    // Tema Rengi
    const Color primaryColor = Color(0xFF2A9D8F);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        appBar: AppBar(
          title: const Text("Hesap Hareketleri", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF264653))),
          backgroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF264653)),
            onPressed: () => Navigator.pop(context),
          ),
          bottom: TabBar(
            indicatorColor: primaryColor,
            indicatorWeight: 3,
            labelColor: primaryColor,
            unselectedLabelColor: Colors.grey,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
            tabs: const [
              Tab(text: "İlanlarım"),
              Tab(text: "Başvurularım"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _MyListingsTab(uid: uid),
            _MyApplicationsTab(uid: uid),
          ],
        ),
      ),
    );
  }
}

// --- 1. SEKME: İLANLARIM ---
class _MyListingsTab extends StatelessWidget {
  final String uid;
  const _MyListingsTab({required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ListingModel>>(
      stream: DatabaseService().getMyListings(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final listings = snapshot.data ?? [];
        if (listings.isEmpty) return _buildEmptyState("Henüz bir ilan açmadınız.", Icons.post_add);

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: listings.length,
          itemBuilder: (context, index) => _ActivityCard(
            item: listings[index],
            isApplication: false,
          ),
        );
      },
    );
  }
}

// --- 2. SEKME: BAŞVURULARIM ---
class _MyApplicationsTab extends StatelessWidget {
  final String uid;
  const _MyApplicationsTab({required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getMyApplications(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final apps = snapshot.data ?? [];
        if (apps.isEmpty) return _buildEmptyState("Henüz bir ilana başvurmadınız.", Icons.touch_app);

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: apps.length,
          itemBuilder: (context, index) {
            final appId = apps[index]['listingId'];
            final appStatus = apps[index]['status']; // pending, approved, completed
            
            // İlan detayını çekmek için FutureBuilder (İdealde bu veri stream ile birleştirilmeli ama şimdilik böyle)
            return FutureBuilder<ListingModel?>(
              future: DatabaseService().getListingById(appId),
              builder: (context, listSnap) {
                if (!listSnap.hasData) return const SizedBox(); // Yüklenirken boş
                return _ActivityCard(
                  item: listSnap.data!,
                  isApplication: true,
                  applicationStatus: appStatus,
                );
              },
            );
          },
        );
      },
    );
  }
}

// --- ORTAK MODERN KART TASARIMI ---
class _ActivityCard extends StatelessWidget {
  final ListingModel item;
  final bool isApplication; // İlan sahibi mi yoksa başvuran mı?
  final String? applicationStatus; // Eğer başvuruysa durumu ne?

  const _ActivityCard({
    required this.item, 
    required this.isApplication,
    this.applicationStatus,
  });

  @override
  Widget build(BuildContext context) {
    // Durum Belirleme
    String statusText = "";
    Color statusColor = Colors.grey;

    if (!isApplication) {
      // Benim İlanımsa
      switch (item.status) {
        case ListingStatus.open: statusText = "Yayında"; statusColor = Colors.green; break;
        case ListingStatus.passive: statusText = "Pasif"; statusColor = Colors.grey; break;
        case ListingStatus.selected: statusText = "İşlem Sürüyor"; statusColor = Colors.blue; break;
        case ListingStatus.completed: statusText = "Tamamlandı"; statusColor = const Color(0xFF264653); break;
      }
    } else {
      // Başvuruysa
      switch (applicationStatus) {
        case 'pending': statusText = "Onay Bekliyor"; statusColor = Colors.orange; break;
        case 'approved': statusText = "Onaylandı"; statusColor = Colors.green; break;
        case 'completed': statusText = "Bitti"; statusColor = const Color(0xFF264653); break;
        default: statusText = "Bilinmiyor";
      }
    }

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: item))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // 1. Görsel (Solda Küçük Kare)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 70,
                  height: 70,
                  color: Colors.grey.shade100,
                  child: item.imageUrls.isNotEmpty
                      ? Image.network(item.imageUrls.first, fit: BoxFit.cover)
                      : Icon(
                          item.type == ListingType.offering ? Icons.volunteer_activism : Icons.handshake,
                          color: Colors.grey.shade400,
                        ),
                ),
              ),
              
              const SizedBox(width: 16),
              
              // 2. Bilgiler
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF264653)),
                    ),
                    const SizedBox(height: 6),
                    // Rozet
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        statusText.toUpperCase(),
                        style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

              // 3. Sağ Ok veya Puan
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.stars, size: 12, color: Colors.orange),
                      const SizedBox(width: 2),
                      Text("${item.points}", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.orange)),
                    ],
                  )
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildEmptyState(String message, IconData icon) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
          child: Icon(icon, size: 40, color: Colors.grey.shade400),
        ),
        const SizedBox(height: 16),
        Text(message, style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
      ],
    ),
  );
}