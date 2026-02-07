import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';

class MyApplicationsScreen extends StatelessWidget {
  const MyApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Giriş yapmış kullanıcının ID'sini alıyoruz
    final uid = FirebaseAuth.instance.currentUser?.uid ?? "";

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Tüm Başvurularım"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // DatabaseService'deki fonksiyonu çağırıyoruz
        stream: DatabaseService().getMyApplications(uid),
        builder: (context, snapshot) {
          // 1. Yükleniyor mu?
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Hata var mı?
          if (snapshot.hasError) {
            return Center(child: Text("Hata oluştu: ${snapshot.error}"));
          }

          // 3. Veri yok mu?
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.folder_off, size: 60, color: Colors.grey.shade300),
                  const SizedBox(height: 10),
                  const Text("Henüz hiç başvurun yok."),
                ],
              ),
            );
          }

          // 4. Verileri Listele
          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              
              // Veritabanındaki alanları alıyoruz
              final String listingId = data['listingId'];
              final String status = data['status'] ?? 'Bilinmiyor';

              // İlanın detaylarını (Başlığını vs.) çekmek için FutureBuilder
              return FutureBuilder<ListingModel?>(
                future: DatabaseService().getListingById(listingId),
                builder: (context, listingSnapshot) {
                  // İlan verisi henüz gelmediyse veya ilanı bulamadıysa
                  if (!listingSnapshot.hasData) {
                    return Card(
                      child: ListTile(
                        leading: const CircularProgressIndicator(strokeWidth: 2),
                        title: Text("İlan Yükleniyor... (ID: $listingId)"),
                      ),
                    );
                  }

                  final listing = listingSnapshot.data!;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      // İlan Resmi
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 60, 
                          height: 60,
                          color: Colors.grey.shade200,
                          child: listing.imageUrls.isNotEmpty 
                              ? Image.network(listing.imageUrls.first, fit: BoxFit.cover)
                              : const Icon(Icons.image),
                        ),
                      ),
                      // İlan Başlığı
                      title: Text(
                        listing.title, 
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      // Durum
                      subtitle: Text(
                        "Durum: ${_statusCevir(status)}", 
                        style: TextStyle(color: _statusRenk(status), fontWeight: FontWeight.bold),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      // Tıklayınca Detaya Git
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: listing)));
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  // Durumu Türkçeye Çeviren Yardımcı
  String _statusCevir(String s) {
    if (s == 'pending') return 'Onay Bekliyor';
    if (s == 'approved') return 'Onaylandı';
    if (s == 'rejected') return 'Reddedildi';
    if (s == 'completed') return 'Tamamlandı';
    return s;
  }

  // Duruma Göre Renk Veren Yardımcı
  Color _statusRenk(String s) {
    if (s == 'pending') return Colors.orange;
    if (s == 'approved') return Colors.green;
    if (s == 'rejected') return Colors.red;
    return Colors.grey;
  }
}