import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // QuerySnapshot için gerekli
import '../services/database_service.dart';
import '../models/listing_model.dart';

class CompletedTasksScreen extends StatelessWidget {
  final String uid;
  const CompletedTasksScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Tamamlanan İşlemler")),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                "Başarıyla Sonuçlanan İyilikler",
                style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ),
            
            // 1. BÖLÜM: Verdiğim İlanlar
            _sec("Verdiğim ve Biten İlanlar"),
            StreamBuilder<List<ListingModel>>(
              stream: DatabaseService().getMyListings(uid),
              builder: (c, s) {
                if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                
                final items = s.data?.where((l) => l.status == ListingStatus.completed).toList() ?? [];
                
                return items.isEmpty
                    ? const Padding(padding: EdgeInsets.all(15.0), child: Text("Tamamlanan ilan yok"))
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        itemBuilder: (cc, i) => ListTile(
                          leading: const Icon(Icons.check_circle, color: Colors.green),
                          title: Text(items[i].title),
                          subtitle: const Text("Tamamlandı ✅"),
                          trailing: Text("${items[i].points} KP", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                        ),
                      );
              },
            ),

            const Divider(),

            // 2. BÖLÜM: Başvurularım (BURASI DÜZELTİLDİ)
            _sec("Başvurduğum ve Biten İşler"),
            StreamBuilder<QuerySnapshot>( // TİPİ DÜZELTTİK: List<Map> yerine QuerySnapshot
              stream: DatabaseService().getMyApplications(uid),
              builder: (c, s) {
                if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!s.hasData) return const Padding(padding: EdgeInsets.all(15.0), child: Text("Kayıt yok"));

                // QuerySnapshot'ı List<Map>'e çeviriyoruz ve filtreliyoruz
                final apps = s.data!.docs
                    .map((doc) => doc.data() as Map<String, dynamic>)
                    .where((a) => a['status'] == 'completed')
                    .toList();

                return apps.isEmpty
                    ? const Padding(padding: EdgeInsets.all(15.0), child: Text("Tamamlanan başvuru yok"))
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: apps.length,
                        itemBuilder: (cc, i) => FutureBuilder<ListingModel?>(
                          future: DatabaseService().getListingById(apps[i]['listingId']),
                          builder: (ccc, ls) {
                            if (!ls.hasData) return const SizedBox(); // Yüklenirken boş
                            return ListTile(
                              leading: const Icon(Icons.task_alt, color: Colors.blue),
                              title: Text(ls.data?.title ?? "..."),
                              subtitle: const Text("İyilik Tamamlandı ✅"),
                            );
                          },
                        ),
                      );
              },
            )
          ],
        ),
      ),
    );
  }

  Widget _sec(String t) => Padding(
    padding: const EdgeInsets.all(15),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(t, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
    ),
  );
}