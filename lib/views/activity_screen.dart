import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Firestore için gerekli
import '../providers/listing_provider.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text("Hesap Hareketleri"),
        centerTitle: false,
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false, // Geri butonunu kapattık
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF2A9D8F),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF2A9D8F),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: "İlanlarım"),
            Tab(text: "Başvurularım"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. SEKME: İLANLARIM
          Consumer<ListingProvider>(
            builder: (context, provider, child) {
              final myListings = provider.listings.where((l) => l.ownerId == currentUid).toList();
              
              if (myListings.isEmpty) {
                return _buildEmptyState("Henüz bir ilan açmadın.", Icons.post_add);
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: myListings.length,
                itemBuilder: (context, index) {
                  return _ActivityCard(item: myListings[index], isApplication: false);
                },
              );
            },
          ),

          // 2. SEKME: BAŞVURULARIM (BURASI GÜNCELLENDİ)
          StreamBuilder<QuerySnapshot>(
            stream: DatabaseService().getMyApplications(currentUid ?? ""),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return _buildEmptyState("Henüz bir ilana başvurmadın.", Icons.touch_app);
              }

              final applications = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: applications.length,
                itemBuilder: (context, index) {
                  final appData = applications[index].data() as Map<String, dynamic>;
                  final listingId = appData['listingId'];
                  final status = appData['status'] ?? 'pending'; // pending, approved, rejected

                  // Başvurulan ilanın detayını çekiyoruz (Resim ve başlık için)
                  return FutureBuilder<ListingModel?>(
                    future: DatabaseService().getListingById(listingId),
                    builder: (context, listingSnapshot) {
                      if (!listingSnapshot.hasData) {
                        return const SizedBox(); // Yüklenirken boş dur
                      }

                      final listing = listingSnapshot.data!;
                      return _ActivityCard(
                        item: listing, 
                        isApplication: true,
                        applicationStatus: status,
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
        ],
      ),
    );
  }
}

// --- KART TASARIMI ---
class _ActivityCard extends StatelessWidget {
  final ListingModel item;
  final bool isApplication;
  final String? applicationStatus; // Başvuru durumu (Onay bekliyor vb.)

  const _ActivityCard({
    required this.item, 
    required this.isApplication,
    this.applicationStatus,
  });

  @override
  Widget build(BuildContext context) {
    final bool isOffering = item.type == ListingType.offering;

    // Başvuru Durumuna Göre Renk ve Metin
    String statusText = "";
    Color statusColor = Colors.grey;

    if (isApplication) {
      switch (applicationStatus) {
        case 'pending':
          statusText = "ONAY BEKLİYOR";
          statusColor = Colors.orange;
          break;
        case 'approved':
          statusText = "ONAYLANDI";
          statusColor = Colors.green;
          break;
        case 'rejected':
          statusText = "REDDEDİLDİ";
          statusColor = Colors.red;
          break;
        default:
          statusText = "İŞLEMDE";
      }
    } else {
      // Benim ilanım ise
      statusText = "YAYINDA";
      statusColor = const Color(0xFF2A9D8F);
    }

    return GestureDetector(
      onTap: () {
        // Karta tıklayınca detayına git
        Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: item)));
      },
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
              // Küçük Resim
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 70,
                  height: 70,
                  color: Colors.grey.shade100,
                  child: item.imageUrls.isNotEmpty
                      ? Image.network(item.imageUrls.first, fit: BoxFit.cover)
                      : Icon(
                          isOffering ? Icons.volunteer_activism : Icons.handshake,
                          color: isOffering ? const Color(0xFF2A9D8F) : const Color(0xFFE9C46A),
                          size: 30,
                        ),
                ),
              ),
              const SizedBox(width: 16),
              // Bilgiler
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
                    
                    // Durum Rozeti
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold
                        ),
                      ),
                    ),
                  ],
                ),
              ),
               // Puan
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.stars, size: 14, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text("${item.points}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}