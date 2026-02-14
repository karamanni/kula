import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';

class MyApplicationsScreen extends StatelessWidget {
  const MyApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? "";

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Tüm Başvurularım"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      // 🟢 DÜZELTME: Veri tipi Stream<List<Map<String, dynamic>>> olarak güncellendi
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: DatabaseService().getMyApplications(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Hata oluştu: ${snapshot.error}"));
          }

          // 🟢 DÜZELTME: snapshot.data!.docs yerine direkt snapshot.data kullanıyoruz
          final apps = snapshot.data ?? [];

          if (apps.isEmpty) {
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

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: apps.length,
            itemBuilder: (context, index) {
              // 🟢 DÜZELTME: Veri artık direkt bir Map
              final data = apps[index];
              
              final String listingId = data['listingId'] ?? '';
              final String status = data['status'] ?? 'pending';

              return FutureBuilder<ListingModel?>(
                future: DatabaseService().getListingById(listingId),
                builder: (context, listingSnapshot) {
                  if (!listingSnapshot.hasData) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const SizedBox(
                          width: 20, height: 20, 
                          child: CircularProgressIndicator(strokeWidth: 2)
                        ),
                        title: Text("İlan Yükleniyor..."),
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
                      title: Text(
                        listing.title, 
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        "Durum: ${_statusCevir(status)}", 
                        style: TextStyle(color: _statusRenk(status), fontWeight: FontWeight.bold),
                      ),
                      trailing: const Icon(Icons.chevron_right),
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

  String _statusCevir(String s) {
    if (s == 'pending') return 'Onay Bekliyor';
    if (s == 'approved') return 'Onaylandı';
    if (s == 'rejected') return 'Reddedildi';
    if (s == 'completed') return 'Tamamlandı';
    return s;
  }

  Color _statusRenk(String s) {
    if (s == 'pending') return Colors.orange;
    if (s == 'approved') return Colors.green;
    if (s == 'rejected') return Colors.red;
    if (s == 'completed') return Colors.blue;
    return Colors.grey;
  }
}