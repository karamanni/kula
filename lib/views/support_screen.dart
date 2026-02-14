import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final Color _tealColor = const Color(0xFF2A9D8F);
  
  // 🔴 ADMİN KONTROLÜ İÇİN SENİN MAİL ADRESİN
  final String _adminEmail = "karamanni@gmail.com";

  @override
  Widget build(BuildContext context) {
    // Mevcut kullanıcının admin olup olmadığını kontrol et
    final user = FirebaseAuth.instance.currentUser;
    final bool isAdmin = user?.email == _adminEmail;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text("Yardım ve Destek", 
          style: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: _tealColor),
        actions: [
          // SADECE ADMİN: Yeni Soru Ekleme Butonu
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => _showEditDialog(context, null, null),
            )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Firestore'daki 'support_info' koleksiyonunu dinle
        stream: FirebaseFirestore.instance.collection('support_info').orderBy('order').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Bir hata oluştu"));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Sana nasıl yardımcı olabiliriz?", 
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
                const SizedBox(height: 20),

                _buildSectionTitle("Bize Ulaşın"),
                _buildContactCard(
                  icon: Icons.email_outlined,
                  title: "E-posta Gönder",
                  subtitle: "destek@kula.app",
                  onTap: () => _launchURL("mailto:karamanni@gmail.com"),
                ),
                _buildContactCard(
                  icon: Icons.chat_bubble_outline,
                  title: "Canlı Destek / WhatsApp",
                  subtitle: "bize ulaşın",
                  onTap: () => _launchURL("https://wa.me/905339245076"),
                ),

                const SizedBox(height: 30),
                _buildSectionTitle("Kula Nasıl Kullanılır?"),

                // VERİTABANINDAN GELEN SORULAR
                if (snapshot.data!.docs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Text("Henüz yardım içeriği eklenmemiş.", style: TextStyle(color: Colors.grey)),
                  ),

                ...snapshot.data!.docs.map((doc) {
                  Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
                  return _buildFAQTile(context, doc.id, data, isAdmin);
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- YARDIMCI METODLAR ---

  // URL Açma Fonksiyonu
  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      debugPrint("Açılamadı: $url");
    }
  }

  // Admin Düzenleme/Ekleme Penceresi
  void _showEditDialog(BuildContext context, String? docId, Map<String, dynamic>? data) {
    final qCtrl = TextEditingController(text: data?['question'] ?? "");
    final aCtrl = TextEditingController(text: data?['answer'] ?? "");
    final oCtrl = TextEditingController(text: data?['order']?.toString() ?? "0");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(docId == null ? "Yeni Madde Ekle" : "Maddeyi Düzenle"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: qCtrl, decoration: const InputDecoration(labelText: "Soru")),
              TextField(controller: aCtrl, maxLines: 4, decoration: const InputDecoration(labelText: "Cevap")),
              TextField(controller: oCtrl, decoration: const InputDecoration(labelText: "Sıralama (0,1,2...)"), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
          ElevatedButton(
            onPressed: () async {
              final Map<String, dynamic> newData = {
                'question': qCtrl.text,
                'answer': aCtrl.text,
                'order': int.tryParse(oCtrl.text) ?? 0,
              };

              if (docId == null) {
                await FirebaseFirestore.instance.collection('support_info').add(newData);
              } else {
                await FirebaseFirestore.instance.collection('support_info').doc(docId).update(newData);
              }
              if (context.mounted) Navigator.pop(ctx);
            },
            child: const Text("Kaydet"),
          )
        ],
      ),
    );
  }

  // --- WIDGET TASARIMLARI ---

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(title, style: TextStyle(color: _tealColor, fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  Widget _buildContactCard({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          // ignore: deprecated_member_use
          decoration: BoxDecoration(color: _tealColor..withValues(alpha:0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: _tealColor),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onTap,
      ),
    );
  }

  Widget _buildFAQTile(BuildContext context, String docId, Map<String, dynamic> data, bool isAdmin) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade100)),
      child: ExpansionTile(
        title: Text(data['question'], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        // SADECE ADMİN: Düzenle ve Sil butonlarını sağ tarafa ekle
        trailing: isAdmin ? Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, size: 18, color: Colors.blue),
              onPressed: () => _showEditDialog(context, docId, data),
            ),
            IconButton(
              icon: const Icon(Icons.delete, size: 18, color: Colors.red),
              onPressed: () async {
                await FirebaseFirestore.instance.collection('support_info').doc(docId).delete();
              },
            ),
          ],
        ) : null,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(data['answer'], style: TextStyle(color: Colors.grey.shade700, fontSize: 13, height: 1.4)),
          ),
        ],
      ),
    );
  }
}