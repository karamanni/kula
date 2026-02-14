import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:yardimsever/providers/auth_provider.dart' as my_auth;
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
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dbService = DatabaseService(); 
    final auth = Provider.of<my_auth.AuthProvider>(context);
    final user = auth.userModel;
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text("Hesap Hareketleri", style: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.bold)),
        centerTitle: false,
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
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
      body: user == null 
        ? const Center(child: Text("Lütfen giriş yapın"))
        : TabBarView(
            controller: _tabController,
            children: [
              // 1. SEKME: İLANLARIM (StreamBuilder - Dokunulmadı)
              StreamBuilder<List<ListingModel>>(
                stream: dbService.getMyListings(currentUid ?? ""),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                     return const Center(child: CircularProgressIndicator());
                  }
                  
                  final myListings = snapshot.data ?? [];
                  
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

              // 2. SEKME: BAŞVURULARIM (StreamBuilder - Dokunulmadı)
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: dbService.getMyApplications(user.uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text("Bir hata oluştu: ${snapshot.error}"));
                  }

                  final applications = snapshot.data ?? [];

                  if (applications.isEmpty) {
                    return _buildEmptyState("Henüz bir başvurunuz bulunmuyor.", Icons.history);
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: applications.length,
                    itemBuilder: (context, index) {
                      final appData = applications[index];
                      
                      return FutureBuilder<ListingModel?>(
                        future: dbService.getListingById(appData['listingId']),
                        builder: (context, listingSnapshot) {
                          if (!listingSnapshot.hasData) return const SizedBox();
                          
                          return _ActivityCard(
                            item: listingSnapshot.data!,
                            isApplication: true,
                            applicationStatus: appData['status'],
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

// --- 🎨 GELİŞTİRİLMİŞ KART TASARIMI (Timeline Eklendi) ---
class _ActivityCard extends StatelessWidget {
  final ListingModel item;
  final bool isApplication;
  final String? applicationStatus;

  const _ActivityCard({
    required this.item, 
    required this.isApplication,
    this.applicationStatus,
  });

  @override
  Widget build(BuildContext context) {
    final bool isOffering = item.type == ListingType.offering;

    // --- 1. DURUM ANALİZİ VE ADIM BELİRLEME ---
    String statusText = "";
    Color statusColor = Colors.grey;
    int currentStep = 1; // 1: Başlangıç, 2: Gelişme, 3: Sonuç

    if (isApplication) {
      // BAŞVURDUĞUM İLANLAR
      switch (applicationStatus) {
        case 'pending': 
          statusText = "ONAY BEKLİYOR"; 
          statusColor = Colors.orange; 
          currentStep = 1;
          break;
        case 'approved': 
          statusText = "ANLAŞMA SAĞLANDI 🤝"; 
          statusColor = const Color(0xFF2A9D8F); // Yeşil
          currentStep = 2;
          break;
        case 'rejected': 
          statusText = "OLUMSUZ / İPTAL"; 
          statusColor = Colors.red; 
          currentStep = 0; // Başarısız adım
          break;
        case 'completed': 
          statusText = "TAMAMLANDI 🎉"; 
          statusColor = Colors.blue; 
          currentStep = 3;
          break;
        default: statusText = "İŞLEMDE";
      }
    } else {
      // SENİN İLANLARIN
      if (item.status == ListingStatus.completed) {
        statusText = "TAMAMLANDI ✅";
        statusColor = Colors.blue;
        currentStep = 3;
      } 
      else if (item.status == ListingStatus.selected) {
        statusText = "SÜREÇ DEVAM EDİYOR";
        statusColor = const Color(0xFFE9C46A); // Sarı
        currentStep = 2;
      } 
      else if (item.applicantCount > 0) {
        statusText = "${item.applicantCount} BAŞVURU VAR";
        statusColor = const Color(0xFFE76F51); // Turuncu
        currentStep = 1;
      } 
      else if (item.status == ListingStatus.open) {
        statusText = "YAYINDA";
        statusColor = const Color(0xFF2A9D8F); // Yeşil
        currentStep = 1;
      } 
      else {
        statusText = "PASİF / İPTAL";
        statusColor = Colors.redAccent;
        currentStep = 0;
      }
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: item)));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20), // Daha yumuşak köşeler
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha:0.05), blurRadius: 15, offset: const Offset(0, 5))
          ],
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          children: [
            // --- ÜST KISIM: RESİM VE BAŞLIK ---
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 60, height: 60,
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
                        Text(
                          statusText,
                          style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  
                  // Bildirim Rozeti (Varsa)
                  if (!isApplication && item.applicantCount > 0 && item.status == ListingStatus.open)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha:0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active, size: 12, color: Colors.red),
                          const SizedBox(width: 4),
                          Text("${item.applicantCount}", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                    )
                  else
                    Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey.shade300),
                ],
              ),
            ),

            // --- ALT KISIM: TIMELINE (ZAMAN ÇİZELGESİ) ---
            if (currentStep != 0) // İptal/Red durumunda gösterme
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: _buildTimeline(currentStep),
              ),
          ],
        ),
      ),
    );
  }

  // --- TIMELINE WIDGET ---
  Widget _buildTimeline(int step) {
    // Adım renkleri
    final activeColor = const Color(0xFF2A9D8F);
    final inactiveColor = Colors.grey.shade300;

    return Row(
      children: [
        _timelineStep(activeColor, true, "Başvuru"),
        _timelineLine(step >= 2 ? activeColor : inactiveColor),
        _timelineStep(step >= 2 ? activeColor : inactiveColor, step >= 2, "Anlaşma"),
        _timelineLine(step >= 3 ? activeColor : inactiveColor),
        _timelineStep(step >= 3 ? activeColor : inactiveColor, step >= 3, "Bitiş"),
      ],
    );
  }

  Widget _timelineStep(Color color, bool isActive, String label) {
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 14, height: 14,
          decoration: BoxDecoration(
            color: isActive ? color : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
            boxShadow: isActive ? [BoxShadow(color: color.withValues(alpha:0.3), blurRadius: 6)] : [],
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: isActive ? Colors.black87 : Colors.grey)),
      ],
    );
  }

  Widget _timelineLine(Color color) {
    return Expanded(
      child: Container(
        height: 2,
        color: color,
        margin: const EdgeInsets.only(bottom: 14, left: 4, right: 4), // Noktalarla hizalamak için margin
      ),
    );
  }
}