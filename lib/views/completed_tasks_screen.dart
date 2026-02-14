import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';

class CompletedTasksScreen extends StatelessWidget {
  final String uid;
  const CompletedTasksScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    // 🟢 HATA DÜZELTME: dbService örneğini burada tanımlıyoruz
    final dbService = DatabaseService();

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
              stream: dbService.getMyListings(uid),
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

            // 2. BÖLÜM: Başvurularım
            _sec("Başvurduğum ve Biten İşler"),
            StreamBuilder<List<Map<String, dynamic>>>(
              // 🟢 HATA DÜZELTME: 'user.uid' yerine dışarıdan gelen 'uid' kullanıldı
              stream: dbService.getMyApplications(uid), 
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text("Hata: ${snapshot.error}"));
                }

                // Sadece 'completed' olan başvuruları filtreleyebilirsin
                final completedItems = snapshot.data?.where((item) => item['status'] == 'completed').toList() ?? [];

                if (completedItems.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(15.0),
                    child: Text("Tamamlanan görev bulunmuyor."),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: completedItems.length,
                  itemBuilder: (context, index) {
                    final data = completedItems[index]; 
                    
                    return Card(
                      child: ListTile(
                        title: Text("Görev ID: ${data['listingId']}"),
                        subtitle: Text("Durum: ${data['status']}", style: const TextStyle(color: Colors.green)),
                        trailing: const Icon(Icons.verified, color: Colors.blue),
                      ),
                    );
                  },
                );
              },
            ), // StreamBuilder kapanışı
          ], // Column children kapanışı
        ), // Column kapanışı
      ), // SingleChildScrollView kapanışı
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