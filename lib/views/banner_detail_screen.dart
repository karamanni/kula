import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart'; // Resim seçmek için
import 'dart:io';
import '../services/database_service.dart'; // Resim yükleme servisi

class BannerDetailScreen extends StatefulWidget {
  final Map<String, dynamic> bannerData;
  final String docId;
  
  const BannerDetailScreen({super.key, required this.bannerData, required this.docId});

  @override
  State<BannerDetailScreen> createState() => _BannerDetailScreenState();
}

class _BannerDetailScreenState extends State<BannerDetailScreen> {
  // 🔴 SENİN EMAİL ADRESİN (ADMİN YETKİSİ İÇİN)
  final String adminEmail = "karamanni@gmail.com"; 

  // Verileri anlık güncellemek için state içinde tutuyoruz
  late Map<String, dynamic> currentData;

  @override
  void initState() {
    super.initState();
    currentData = widget.bannerData;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final bool isAdmin = user?.email == adminEmail;

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true, // Resim en tepeye çıksın
      appBar: AppBar(
        backgroundColor: Colors.transparent, 
        elevation: 0,
        // Geri Dön butonu (Arkasında siyah gölge var)
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha:0.4), shape: BoxShape.circle),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        actions: [
          // SADECE ADMİN GÖRÜR: DÜZENLE VE SİL
          if (isAdmin) ...[
            // DÜZENLE BUTONU
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha:0.4), shape: BoxShape.circle),
              child: IconButton(
                icon: const Icon(Icons.edit, color: Colors.blueAccent),
                onPressed: () => _showEditDialog(context),
              ),
            ),
            // SİL BUTONU
            Container(
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha:0.4), shape: BoxShape.circle),
              child: IconButton(
                icon: const Icon(Icons.delete, color: Colors.redAccent),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text("Bannerı Sil"),
                      content: const Text("Bu banner kalıcı olarak silinecek. Emin misin?"),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text("İptal")),
                        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text("SİL", style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    await FirebaseFirestore.instance.collection('banners').doc(widget.docId).delete();
                    // ✅ DÜZELTME 1: İşlem bitti, ekran hala açık mı?
                    if (!context.mounted) return;

    // 5. Sayfayı kapat
    Navigator.pop(context);
  }
                },
              ),
            ),
          ]
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. TAM EKRAN GÖRSEL
            Hero(
              tag: widget.docId,
              child: Container(
                width: double.infinity,
                height: 350,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: NetworkImage(currentData['imageUrl'] ?? ""),
                    fit: BoxFit.cover,
                    onError: (exception, stackTrace) { debugPrint('Banner hatası: $exception'); },
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.white.withValues(alpha:0.9), Colors.transparent],
                      stops: const [0.0, 0.4],
                    ),
                  ),
                ),
              ),
            ),
            
            // 2. İÇERİK ALANI
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currentData['title'] ?? "Başlık Yok",
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF264653)),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    currentData['subtitle'] ?? "",
                    style: const TextStyle(fontSize: 18, color: Colors.grey, fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 24),
                  Text(
                    currentData['description'] ?? "Açıklama bulunamadı.",
                    style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
                  ),
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- DÜZENLEME PENCERESİ ---
  void _showEditDialog(BuildContext context) {
    final titleCtrl = TextEditingController(text: currentData['title']);
    final subCtrl = TextEditingController(text: currentData['subtitle']);
    final descCtrl = TextEditingController(text: currentData['description']);
    File? selectedImage;
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text("Banner Düzenle"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final XFile? img = await ImagePicker().pickImage(source: ImageSource.gallery);
                    if (img != null) setStateDialog(() => selectedImage = File(img.path));
                  },
                  child: Container(
                    height: 120, width: double.infinity,
                    decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(12)),
                    child: selectedImage != null 
                        ? Image.file(selectedImage!, fit: BoxFit.cover) 
                        : Image.network(
                            currentData['imageUrl'], 
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 50, color: Colors.grey),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: "Başlık")),
                TextField(controller: subCtrl, decoration: const InputDecoration(labelText: "Alt Başlık")),
                TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: "Açıklama")),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("İPTAL", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                setStateDialog(() => isLoading = true);
                
                try {
                  String imageUrl = currentData['imageUrl'];
                  // Eğer yeni resim seçildiyse yükle
                  if (selectedImage != null) {
                    final url = await DatabaseService().uploadBannerImage(selectedImage!);
                    if (url != null) imageUrl = url;
                  }

                  final newData = {
                    'title': titleCtrl.text,
                    'subtitle': subCtrl.text,
                    'description': descCtrl.text,
                    'imageUrl': imageUrl,
                  };

                  await FirebaseFirestore.instance.collection('banners').doc(widget.docId).update(newData);
                  
                  if (mounted) {
                    setState(() => currentData = {...currentData, ...newData});
                  }
                } catch (e) {
                  debugPrint("Güncelleme hatası: $e");
                }
                
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: isLoading ? const CircularProgressIndicator() : const Text("GÜNCELLE"),
            )
          ],
        ),
      ),
    );
  }
}
