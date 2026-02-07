import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';
class PublicProfileScreen extends StatelessWidget {
  final String uid;
  const PublicProfileScreen({super.key, required this.uid});
  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: Colors.grey[50], appBar: AppBar(title: const Text("Kullanıcı Detayı")), body: FutureBuilder<UserModel?>(future: DatabaseService().getUser(uid), builder: (c, s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final u = s.data; if (u == null) return const Center(child: Text("Bulunamadı"));
      return SingleChildScrollView(child: Column(children: [
          Container(width: double.infinity, color: Colors.white, padding: const EdgeInsets.all(30), child: Column(children: [const CircleAvatar(radius: 60, backgroundColor: Colors.blue, child: Icon(Icons.person, size: 60, color: Colors.white)), const SizedBox(height: 15), Text(u.displayName ?? "Gönüllü", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), Text("${u.totalPoints} KP", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 18))])),
          _card("Uzmanlık", [_t(Icons.work_outline, "Meslek", u.profession ?? "Girilmedi"), _t(Icons.star_outline, "Beceriler", u.skills.join(', '))]),
          _card("İletişim", [_t(Icons.phone_android, "Telefon", u.phoneNumber ?? "Gizli"), _t(Icons.location_on_outlined, "Adres", u.address ?? "Gizli")]),
      ]));
    }));
  }
  Widget _card(String t, List<Widget> c) => Container(width: double.infinity, margin: const EdgeInsets.only(top: 10), color: Colors.white, padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)), ...c]));
  Widget _t(IconData i, String t, String v) => ListTile(contentPadding: EdgeInsets.zero, leading: Icon(i), title: Text(t, style: const TextStyle(fontSize: 12)), subtitle: Text(v, style: const TextStyle(fontWeight: FontWeight.bold)));
}
