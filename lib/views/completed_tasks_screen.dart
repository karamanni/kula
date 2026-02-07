import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
class CompletedTasksScreen extends StatelessWidget {
  final String uid;
  const CompletedTasksScreen({super.key, required this.uid});
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text("Tamamlanan İşlemler")), body: SingleChildScrollView(child: Column(children: [
      const Padding(padding: EdgeInsets.all(20), child: Text("Başarıyla Sonuçlanan İyilikler", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
      _sec("Verdiğim ve Biten İlanlar"),
      StreamBuilder<List<ListingModel>>(stream: DatabaseService().getMyListings(uid), builder: (c, s) {
        final items = s.data?.where((l) => l.status == ListingStatus.completed).toList() ?? [];
        return items.isEmpty ? const Text("Kayıt yok") : ListView.builder(shrinkWrap: true, itemCount: items.length, itemBuilder: (cc, i) => ListTile(title: Text(items[i].title), subtitle: const Text("Tamamlandı ✅"), trailing: Text("${items[i].points} KP")));
      }),
      const Divider(),
      _sec("Başvurduğum ve Biten İşler"),
      StreamBuilder<List<Map<String, dynamic>>>(stream: DatabaseService().getMyApplications(uid), builder: (c, s) {
        final apps = s.data?.where((a) => a['status'] == 'completed').toList() ?? [];
        return apps.isEmpty ? const Text("Kayıt yok") : ListView.builder(shrinkWrap: true, itemCount: apps.length, itemBuilder: (cc, i) => FutureBuilder<ListingModel?>(future: DatabaseService().getListingById(apps[i]['listingId']), builder: (ccc, ls) => ListTile(title: Text(ls.data?.title ?? "..."), subtitle: const Text("İyilik Tamamlandı ✅"))));
      })
    ])));
  }
  Widget _sec(String t) => Padding(padding: const EdgeInsets.all(15), child: Align(alignment: Alignment.centerLeft, child: Text(t, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))));
}
