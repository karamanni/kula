import 'package:flutter/material.dart';
import 'my_listings_screen.dart';
import 'my_applications_screen.dart';

class AccountActivityScreen extends StatelessWidget {
  final String uid;
  const AccountActivityScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Hesap Hareketleri")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Verdiğim İlanlar (Buraya dokunmadık, uid göndermeye devam ediyor)
          _activityTile(
            context, 
            Icons.list_alt, 
            "Verdiğim İlanlar", 
            "Aktif ve bekleyen ilanlarınız", 
            Colors.blue, 
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => MyListingsScreen(uid: uid)))
          ),
          
          const SizedBox(height: 12),
          
          // 2. Başvurularım (DÜZELTİLDİ: 'uid' parametresi silindi ve 'const' eklendi)
          _activityTile(
            context, 
            Icons.check_circle_outline, 
            "Başvurularım", 
            "Yaptığınız tüm başvurular", 
            Colors.orange, 
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyApplicationsScreen()))
          ),
        ],
      ),
    );
  }

  Widget _activityTile(BuildContext context, IconData icon, String title, String sub, Color color, VoidCallback onTap) {
    return Card(
      elevation: 2, 
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: Container(
          padding: const EdgeInsets.all(10), 
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle
          ), 
          child: Icon(icon, color: color)
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(sub), 
        trailing: const Icon(Icons.chevron_right), 
        onTap: onTap,
      ),
    );
  }
}