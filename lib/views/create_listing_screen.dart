import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import '../models/listing_model.dart';
import '../services/database_service.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'main_navigation_screen.dart';
import 'pre_listing_screen.dart'; 

class CreateListingScreen extends StatefulWidget {
  final ListingModel? existingListing;
  final ListingType? initialType;
  final String? initialTitle;
  final String? initialDescription;
  final List<File>? initialImages;

  const CreateListingScreen({
    super.key,
    this.existingListing,
    this.initialType,
    this.initialTitle,
    this.initialDescription,
    this.initialImages,
  });

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;

  LatLng _selectedLocation = const LatLng(39.9334, 32.8597);
  ListingType _selectedType = ListingType.offering;

  double _points = 10.0;
  DateTime _expirationDate = DateTime.now().add(const Duration(days: 7));

  bool _isLoading = false;
  bool _isCheckingAccess = true;
  bool _hasAccess = true;

  GoogleMapController? _mapController;
  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();

  final Color _tealColor = const Color(0xFF2A9D8F);
  final Color _orangeColor = const Color(0xFFE76F51);
  final Color _darkBlue = const Color(0xFF264653);

  @override
  void initState() {
    super.initState();

    // 🟢 Gemini'den gelen başlık ve açıklamayı Controller'lara bağla
    _titleController = TextEditingController(
      text: widget.existingListing?.title ?? widget.initialTitle ?? ""
    );
    _descController = TextEditingController(
      text: widget.existingListing?.description ?? widget.initialDescription ?? ""
    );

    _selectedType = widget.initialType ?? (widget.existingListing?.type ?? ListingType.offering);
    _points = (widget.existingListing?.points ?? 10).toDouble();

    // 🟢 Gemini'den gelen resimleri listeye aktar
    if (widget.initialImages != null && widget.initialImages!.isNotEmpty) {
      _selectedImages.addAll(widget.initialImages!);
    }

    _checkUserAccess();

    if (widget.existingListing != null) {
      _selectedLocation = LatLng(widget.existingListing!.latitude, widget.existingListing!.longitude);
    } else {
      _determinePosition();
    }
  }

  Future<void> _checkUserAccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await DatabaseService().getUser(user.uid);
      if (mounted) {
        setState(() {
          _hasAccess = userDoc?.canPostListing ?? true;
          _isCheckingAccess = false;
        });
      }
    }
  }

  Future<void> _determinePosition() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      Position position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
      if (mounted) {
        setState(() => _selectedLocation = LatLng(position.latitude, position.longitude));
        _mapController?.animateCamera(CameraUpdate.newLatLng(_selectedLocation));
      }
    } catch (e) {
      debugPrint("Konum alınamadı: $e");
    }
  }

  void _submit(bool isOffering) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen en az bir resim ekleyin.")));
      return;
    }

    setState(() {
      _isLoading = true;
      _selectedType = isOffering ? ListingType.offering : ListingType.seeking;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Oturum bulunamadı.");

      final String listingId = widget.existingListing?.id ?? const Uuid().v4();
      List<String> imageUrls = widget.existingListing?.imageUrls ?? [];

      if (_selectedImages.isNotEmpty) {
        imageUrls = await DatabaseService().uploadImages(_selectedImages, listingId);
      }

      final listing = ListingModel(
        id: listingId,
        ownerId: user.uid,
        type: _selectedType,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        points: _points.toInt(),
        latitude: _selectedLocation.latitude,
        longitude: _selectedLocation.longitude,
        status: ListingStatus.open,
        createdAt: widget.existingListing?.createdAt ?? DateTime.now(),
        imageUrls: imageUrls,
      );

      await FirebaseFirestore.instance.collection('listings').doc(listingId).set({
        ...listing.toMap(),
        'expirationDate': _expirationDate.toIso8601String(),
      });

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationScreen(initialIndex: 0)),
          (route) => false,
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (!_hasAccess) return _buildAccessDeniedScreen();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("İlanı Detaylandır", style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded), onPressed: () => Navigator.pop(context)),
        backgroundColor: Colors.white,
        foregroundColor: _darkBlue,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),
                          // 1. EN ÜSTTE FOTOĞRAF ALANI (Nöro-Tasarım)
                          _buildTopImageArea(),

                          const SizedBox(height: 30),
                          Text("İlan Bilgileri", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _darkBlue)),
                          const SizedBox(height: 15),

                          _buildModernTextField(
                              controller: _titleController,
                              label: "Başlık",
                              hint: "Ürün adını girin",
                              icon: Icons.edit_note_rounded),
                          const SizedBox(height: 15),
                          _buildModernTextField(
                              controller: _descController,
                              label: "Açıklama",
                              hint: "Samimi bir detay yazın",
                              icon: Icons.description_rounded,
                              maxLines: 4),

                          const SizedBox(height: 25),
                          _buildPointsSlider(),

                          const SizedBox(height: 25),
                          const Text("Konum", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 10),
                          _buildMapArea(),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),

                // 2. EN ALTTA SABİT BUTONLAR
                _buildBottomButtons(),
              ],
            ),
    );
  }

  Widget _buildTopImageArea() {
    return Center(
      child: GestureDetector(
        onTap: () {
          // 🟢 GÜNCELLEME: Mevcut resimleri koruyarak PreListingScreen'e (Kameraya) döner
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PreListingScreen(
                autoStartCamera: true,
                existingImages: List.from(_selectedImages), // Resimleri kopyalayarak gönder
              )
            ),
          );
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Dış Gölge ve Halka
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: _tealColor.withOpacity(0.15), blurRadius: 30, spreadRadius: 5),
                ],
              ),
            ),
            // Resim Kabı
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
                image: _selectedImages.isNotEmpty
                    ? DecorationImage(image: FileImage(_selectedImages.first), fit: BoxFit.cover)
                    : null,
                color: Colors.grey.shade100,
              ),
              child: _selectedImages.isEmpty
                  ? Icon(Icons.add_a_photo_rounded, size: 40, color: _tealColor.withOpacity(0.5))
                  : null,
            ),
            // Artı/Değiştir İkonu (Yeni resim ekleme vurgusu)
            Positioned(
              bottom: 5,
              right: 5,
              child: CircleAvatar(
                backgroundColor: _tealColor,
                radius: 18,
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: _buildActionBtn("DESTEK OL", _tealColor, () => _submit(true)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionBtn("YARDIM İSTE", _orangeColor, () => _submit(false)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBtn(String label, Color color, VoidCallback onTap) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
    );
  }

  Widget _buildPointsSlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("İyilik Puanı (KP)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text("${_points.toInt()} KP",
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: _tealColor)),
          ],
        ),
        Slider(
          value: _points,
          min: 1,
          max: 100,
          divisions: 99,
          activeColor: _tealColor,
          inactiveColor: _tealColor.withOpacity(0.2),
          onChanged: (v) => setState(() => _points = v),
        ),
      ],
    );
  }

  Widget _buildMapArea() {
    return Container(
      height: 180,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: _selectedLocation, zoom: 14),
          onMapCreated: (c) => _mapController = c,
          onTap: (latLng) => setState(() => _selectedLocation = latLng),
          markers: {Marker(markerId: const MarkerId("selected"), position: _selectedLocation)},
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
            Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())
          },
        ),
      ),
    );
  }

  Widget _buildModernTextField(
      {required TextEditingController controller,
      required String label,
      required String hint,
      required IconData icon,
      int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: (v) => v!.isEmpty ? "Lütfen bu alanı doldurun" : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildAccessDeniedScreen() {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.gavel_rounded, size: 80, color: Colors.red),
              const SizedBox(height: 20),
              const Text("Erişim Kısıtlandı", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const Text("İlan verme yetkiniz askıya alınmıştır.", textAlign: TextAlign.center),
              const SizedBox(height: 30),
              ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text("Geri Dön")),
            ],
          ),
        ),
      ),
    );
  }
}