import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/gemini_service.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
import 'create_listing_screen.dart';
import 'main_navigation_screen.dart';

class PreListingScreen extends StatefulWidget {
  final bool autoStartCamera;
  final List<File>? existingImages; // CreateListingScreen'den geri dönerken resimleri korumak için

  const PreListingScreen({
    super.key, 
    this.autoStartCamera = false,
    this.existingImages,
  });

  @override
  State<PreListingScreen> createState() => _PreListingScreenState();
}

class _PreListingScreenState extends State<PreListingScreen> {
  final List<File> _images = [];
  final ImagePicker _picker = ImagePicker();
  bool _isProcessing = false;
  String _statusMessage = "";

  final Color _tealColor = const Color(0xFF2A9D8F);
  final Color _orangeColor = const Color(0xFFE76F51);
  final Color _darkBlue = const Color(0xFF264653);

  @override
  void initState() {
    super.initState();
    // Eğer önceki sayfadan gelen resimler varsa listeye ekle
    if (widget.existingImages != null) {
      _images.addAll(widget.existingImages!);
    }
    
    if (widget.autoStartCamera) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) _pickImage(ImageSource.camera);
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? photo = await _picker.pickImage(source: source, imageQuality: 50);
    if (photo != null) setState(() => _images.add(File(photo.path)));
  }

  // --- 🚀 ADIM 1: ANALİZ ET VE DÜZENLENEBİLİR ÖNİZLEME GÖSTER ---
  Future<void> _startAIFlow(bool isOffering) async {
    if (_images.isEmpty) {
      _showSnack("Lütfen önce bir fotoğraf çekin 📸");
      return;
    }
    setState(() { _isProcessing = true; _statusMessage = "İlanın hazırlanıyor..."; });

    try {
      final aiResult = await GeminiService().generateListingContent(_images, isOffering);
      
      if (aiResult != null && aiResult.containsKey('error')) {
        _showErrorDialog(aiResult['error']!);
        setState(() => _isProcessing = false);
        return;
      }

      setState(() => _isProcessing = false);
      
      // Düzenlenebilir pencereyi aç
      _showPreviewSheet(
        title: aiResult?['title'] ?? "İyilik İlanı",
        desc: aiResult?['description'] ?? "",
        isOffering: isOffering
      );
    } catch (e) {
      setState(() => _isProcessing = false);
      _showSnack("Hata oluştu: $e");
    }
  }

  // --- 📝 ADIM 2: DÜZENLENEBİLİR ONAY PENCERESİ ---
  void _showPreviewSheet({required String title, required String desc, required bool isOffering}) {
    final TextEditingController editTitleCtrl = TextEditingController(text: title);
    final TextEditingController editDescCtrl = TextEditingController(text: desc);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.vertical(top: Radius.circular(32))
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              const Text("İlan Taslağın Hazır! ✨", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              
              // Düzenlenebilir Başlık
              TextField(
                controller: editTitleCtrl,
                decoration: InputDecoration(
                  labelText: "İlan Başlığı",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.edit, size: 18),
                ),
              ),
              const SizedBox(height: 15),
              
              // Düzenlenebilir Açıklama
              TextField(
                controller: editDescCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: "Açıklama",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),

              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (c) => CreateListingScreen(
                          initialImages: _images, 
                          initialTitle: editTitleCtrl.text, 
                          initialDescription: editDescCtrl.text, 
                          initialType: isOffering ? ListingType.offering : ListingType.seeking,
                        )));
                      },
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      child: const Text("DÜZENLE"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () { 
                        Navigator.pop(context); 
                        _directPublish(editTitleCtrl.text, editDescCtrl.text, isOffering); 
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isOffering ? _tealColor : _orangeColor, 
                        foregroundColor: Colors.white, 
                        padding: const EdgeInsets.symmetric(vertical: 16), 
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                      ),
                      child: const Text("YAYINLA"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // --- ✨ ADIM 3: OTOMATİK HIZLI YAYINLA ---
  Future<void> _directPublish(String title, String desc, bool isOffering) async {
    setState(() { _isProcessing = true; _statusMessage = "İlanın yayına alınıyor..."; });
    try {
      Position pos = await Geolocator.getCurrentPosition();
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Oturum bulunamadı");

      final String listingId = const Uuid().v4();
      final List<String> urls = await DatabaseService().uploadImages(_images, listingId);

      final listing = ListingModel(
        id: listingId, 
        ownerId: user.uid, 
        type: isOffering ? ListingType.offering : ListingType.seeking,
        title: title, 
        description: desc, 
        points: 1, 
        latitude: pos.latitude, 
        longitude: pos.longitude,
        status: ListingStatus.open, 
        createdAt: DateTime.now(), 
        imageUrls: urls,
      );

      await FirebaseFirestore.instance.collection('listings').doc(listingId).set({
        ...listing.toMap(), 
        'expirationDate': DateTime.now().add(const Duration(days: 30)).toIso8601String()
      });

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context, 
          MaterialPageRoute(builder: (context) => const MainNavigationScreen(initialIndex: 0)), 
          (route) => false
        );
        _showSnack("Harika! İlanın artık yayında. ✨", isSuccess: true);
      }
    } catch (e) {
      _showSnack("Hata: $e");
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent, 
        elevation: 0, 
        leading: IconButton(
          onPressed: () => Navigator.pop(context), 
          icon: const Icon(Icons.close_rounded, color: Colors.black87)
        )
      ),
      body: _isProcessing 
        ? _buildLoadingState() 
        : Column(
            children: [
              const SizedBox(height: 10),
              _buildCenterActionArea(),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(child: _buildActionButton("DESTEK OL", "Hediye Et", _tealColor, Icons.volunteer_activism, () => _startAIFlow(true))),
                    const SizedBox(width: 12),
                    Expanded(child: _buildActionButton("YARDIM İSTE", "Arıyorum", _orangeColor, Icons.back_hand, () => _startAIFlow(false))),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
    );
  }

  Widget _buildActionButton(String title, String sub, Color color, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color, 
          borderRadius: BorderRadius.circular(24), 
          boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white), 
            const SizedBox(height: 8), 
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), 
            Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 10))
          ]
        ),
      ),
    );
  }

  Widget _buildCenterActionArea() {
    return Column(
      children: [
        GestureDetector(
          onTap: () => _pickImage(ImageSource.camera),
          child: Container(
            width: 150, height: 150,
            decoration: BoxDecoration(
              color: Colors.white, 
              shape: BoxShape.circle, 
              boxShadow: [BoxShadow(color: _tealColor.withOpacity(0.2), blurRadius: 40, spreadRadius: 10)], 
              border: Border.all(color: _tealColor.withOpacity(0.1), width: 10)
            ),
            child: Icon(Icons.camera_alt_rounded, size: 60, color: _tealColor),
          ),
        ),
        const SizedBox(height: 40),
        if (_images.isNotEmpty) _buildImagePreviewList(),
      ]
    );
  }

  Widget _buildImagePreviewList() {
    return SizedBox(
      height: 100, 
      child: ListView.builder(
        scrollDirection: Axis.horizontal, 
        padding: const EdgeInsets.symmetric(horizontal: 40), 
        itemCount: _images.length, 
        itemBuilder: (context, index) => Stack(
          children: [
            Container(
              width: 100, 
              margin: const EdgeInsets.only(right: 12), 
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20), 
                image: DecorationImage(image: FileImage(_images[index]), fit: BoxFit.cover)
              )
            ), 
            Positioned(
              top: 4, right: 16, 
              child: GestureDetector(
                onTap: () => setState(() => _images.removeAt(index)), 
                child: const CircleAvatar(radius: 10, backgroundColor: Colors.red, child: Icon(Icons.close, size: 12, color: Colors.white))
              )
            )
          ]
        )
      )
    );
  }

  Widget _buildLoadingState() { return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const CircularProgressIndicator(), const SizedBox(height: 20), Text(_statusMessage)])); }
  void _showErrorDialog(String msg) { showDialog(context: context, builder: (c) => AlertDialog(title: const Text("Hata"), content: Text(msg), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text("Tamam"))])); }
  void _showSnack(String msg, {bool isSuccess = false}) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: isSuccess ? _tealColor : Colors.redAccent)); }
}