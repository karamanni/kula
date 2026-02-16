import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import '../models/listing_model.dart';
import '../services/database_service.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../services/image_service.dart';
import 'main_navigation_screen.dart';

class CreateListingScreen extends StatefulWidget {
  final ListingModel? existingListing;
  final ListingType? initialType;

  const CreateListingScreen({super.key, this.existingListing, this.initialType});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  
  LatLng _selectedLocation = const LatLng(39.9334, 32.8597); 
  late ListingType _selectedType;
  
  // 🟢 YENİ: Puan ve Tarih Değişkenleri
  double _points = 10.0; // Slider için double kullanıyoruz
  DateTime _expirationDate = DateTime.now().add(const Duration(days: 7)); // Varsayılan 7 gün

  bool _isLoading = false;
  bool _isCheckingAccess = true;
  bool _hasAccess = true;

  GoogleMapController? _mapController;
  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isCompressing = false;

  final Color _tealColor = const Color(0xFF2A9D8F);
  final Color _mustardColor = const Color(0xFFE9C46A);

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.existingListing?.title ?? "");
    _descController = TextEditingController(text: widget.existingListing?.description ?? "");
    _selectedType = widget.initialType ?? (widget.existingListing?.type ?? ListingType.offering);
    
    // Puanı yükle (Varsa)
    _points = (widget.existingListing?.points ?? 10).toDouble();
    
    // Tarihi Yükle (Modelde varsa, yoksa varsayılan)
    // Not: Modelde expirationDate alanı yoksa burayı atlar, submit kısmında map olarak göndeririz.
    
    _checkUserAccess();

    if (widget.existingListing != null) {
      _selectedLocation = LatLng(widget.existingListing!.latitude, widget.existingListing!.longitude);
    } else {
      _determinePosition();
    }
  }

  // 🛡️ KULLANICI ENGELİ SORGULAMA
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

  // 🟢 TARİH SEÇİCİ (Max 30 Gün)
  Future<void> _pickExpirationDate() async {
    final now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expirationDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)), // 🟢 Maksimum 30 gün
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: _selectedType == ListingType.offering ? _tealColor : _mustardColor, // Tema rengi
              onPrimary: Colors.white,
              onSurface: const Color(0xFF264653),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        // Seçilen günün son saniyesine ayarla (23:59:59)
        _expirationDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      });
    }
  }

  String _formatDate(DateTime date) => "${date.day}.${date.month}.${date.year}";
  
  String _getRemainingTime() {
    final diff = _expirationDate.difference(DateTime.now());
    if (diff.inDays == 0) return "${diff.inHours} saat kaldı";
    return "${diff.inDays} gün yayında kalacak";
  }

  Future<void> _pickImages() async {
    if (_selectedImages.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Maksimum 5 resim ekleyebilirsiniz.")));
      return;
    }
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() => _isCompressing = true);
      for (var xFile in images) {
        if (_selectedImages.length < 5) {
          File? compressed = await ImageService.compressImage(File(xFile.path));
          if (compressed != null) setState(() => _selectedImages.add(compressed));
        }
      }
      setState(() => _isCompressing = false);
    }
  }

  Future<void> _determinePosition() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      Position position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
      if(mounted) {
        setState(() => _selectedLocation = LatLng(position.latitude, position.longitude));
        _mapController?.animateCamera(CameraUpdate.newLatLng(_selectedLocation));
      }
    } catch (e) { debugPrint("Konum alınamadı: $e"); }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLocation.latitude == 0 && _selectedLocation.longitude == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen haritadan geçerli bir konum seçin.")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Oturum bulunamadı.");

      final String listingId = widget.existingListing?.id ?? const Uuid().v4();
      List<String> finalUrls = widget.existingListing?.imageUrls ?? [];

      if (_selectedImages.isNotEmpty) {
        finalUrls = await DatabaseService().uploadImages(_selectedImages, listingId).timeout(const Duration(seconds: 20));
      }

      final listing = ListingModel(
        id: listingId,
        ownerId: user.uid,
        type: _selectedType,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        points: _points.toInt(), // 🟢 Double'dan Int'e çevirdik
        latitude: _selectedLocation.latitude,
        longitude: _selectedLocation.longitude,
        status: widget.existingListing?.status ?? ListingStatus.open,
        createdAt: widget.existingListing?.createdAt ?? DateTime.now(),
        imageUrls: finalUrls,
        acceptedApplicantId: widget.existingListing?.acceptedApplicantId,
        ownerConfirmed: widget.existingListing?.ownerConfirmed ?? false,
        applicantConfirmed: widget.existingListing?.applicantConfirmed ?? false,
      );

      // 🟢 Tarihi eklemek için Model'i Map'e çevirip manuel ekleme yapıyoruz
      // (Eğer ListingModel'de expirationDate alanı yoksa bu yöntem hayat kurtarır)
      Map<String, dynamic> dataToSave = listing.toMap();
      dataToSave['expirationDate'] = _expirationDate.toIso8601String();

      if (widget.existingListing == null) {
        // Yeni kayıt (Escrow sistemi ile)
        // createListingWithEscrow sadece ListingModel alıyorsa, tarihi sonradan update ederiz.
        await DatabaseService().createListingWithEscrow(listing);
        await FirebaseFirestore.instance.collection('listings').doc(listingId).update({
          'expirationDate': _expirationDate.toIso8601String()
        });
      } else {
        // Güncelleme
        await FirebaseFirestore.instance.collection('listings').doc(listingId).update(dataToSave);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("İlan başarıyla yayınlandı!"), backgroundColor: Color(0xFF2A9D8F)));
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const MainNavigationScreen(initialIndex: 1)),
              (route) => false,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Hata"),
            content: Text("İşlem başarısız: $e"),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Tamam"))],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_hasAccess) {
      return _buildAccessDeniedScreen();
    }

    final bool isOffering = _selectedType == ListingType.offering;
    final Color activeColor = isOffering ? _tealColor : _mustardColor;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.existingListing == null ? (isOffering ? "Destek Ol" : "Yardım İste") : "İlanı Düzenle"),
        centerTitle: true,
      ),
      body: _isLoading 
          ? Center(child: CircularProgressIndicator(color: activeColor)) 
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Ne yapmak istiyorsun?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildTypeCard(title: "Destek Ol", subtitle: "Vereceğim", icon: Icons.volunteer_activism, type: ListingType.offering, isSelected: isOffering, color: _tealColor),
                        const SizedBox(width: 12),
                        _buildTypeCard(title: "Yardım İste", subtitle: "Arıyorum", icon: Icons.handshake, type: ListingType.seeking, isSelected: !isOffering, color: _mustardColor),
                      ],
                    ),
                    const SizedBox(height: 30),
                    
                    _buildModernTextField(controller: _titleController, label: "İlan Başlığı", hint: "Örn: Özel ders", icon: Icons.title, maxLength: 50),
                    const SizedBox(height: 20),
                    _buildModernTextField(controller: _descController, label: "Açıklama", hint: "Detayları yaz...", icon: Icons.description_outlined, maxLines: 4, maxLength: 300),
                    const SizedBox(height: 30),
                    
                    const Text("İlan Resimleri", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _buildImagePickerArea(activeColor),
                    const SizedBox(height: 30),

                    // 🟢 YENİ: PUAN SEÇİMİ (1-100 Slider)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("İyilik Puanı (KP)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Text("${_points.toInt()} KP", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: activeColor)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      isOffering ? "Bu iyilik için kaç puan kazanmak istersin?" : "Bu destek için kaç puan verirsin?",
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    Slider(
                      value: _points,
                      min: 1, max: 100, divisions: 99,
                      activeColor: activeColor,
                      inactiveColor: activeColor..withValues(alpha:0.2),
                      label: _points.toInt().toString(),
                      onChanged: (v) => setState(() => _points = v),
                    ),
                    
                    const SizedBox(height: 20),

                    // 🟢 YENİ: TARİH SEÇİMİ (Max 30 Gün)
                    const Text("Geçerlilik Süresi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: _pickExpirationDate,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: activeColor..withValues(alpha:0.1), borderRadius: BorderRadius.circular(10)),
                              child: Icon(Icons.calendar_today_rounded, color: activeColor, size: 20),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_formatDate(_expirationDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                Text(_getRemainingTime(), style: TextStyle(color: activeColor, fontSize: 12, fontWeight: FontWeight.w600)),
                              ],
                            ),
                            const Spacer(),
                            const Icon(Icons.edit, size: 18, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),
                    const Text("Konum Seçimi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _buildMapArea(activeColor),
                    const SizedBox(height: 40),
                    
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(backgroundColor: activeColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        child: const Text("İlanı Yayınla", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAccessDeniedScreen() {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.gavel_rounded, size: 100, color: Color(0xFFE76F51)),
            const SizedBox(height: 24),
            const Text("Erişim Kısıtlandı", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
            const SizedBox(height: 16),
            const Text("İlanlarınız topluluk tarafından 'Dürüst Değil' olarak işaretlendiği için ilan verme yetkiniz askıya alınmıştır.", textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.grey, height: 1.5)),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF264653), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text("Geri Dön", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapArea(Color activeColor) {
    return Container(
      height: 250,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(target: _selectedLocation, zoom: 14),
              onMapCreated: (c) => _mapController = c,
              onTap: (latLng) => setState(() => _selectedLocation = latLng),
              markers: { Marker(markerId: const MarkerId("selected"), position: _selectedLocation) },
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{ Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()) },
            ),
            Positioned(bottom: 10, left: 10, child: FloatingActionButton.small(backgroundColor: Colors.white, onPressed: _determinePosition, child: const Icon(Icons.my_location, color: Colors.black87))),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePickerArea(Color activeColor) {
    return SizedBox(
      height: 100,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          GestureDetector(
            onTap: _isCompressing ? null : _pickImages,
            child: Container(
              width: 100,
              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
              child: _isCompressing ? const Center(child: CircularProgressIndicator(strokeWidth: 2)) : Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo, color: activeColor), Text("${_selectedImages.length}/5", style: const TextStyle(fontSize: 12, color: Colors.grey))]),
            ),
          ),
          ..._selectedImages.asMap().entries.map((entry) => Container(
                width: 100, margin: const EdgeInsets.only(left: 10),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), image: DecorationImage(image: FileImage(entry.value), fit: BoxFit.cover)),
              )),
        ],
      ),
    );
  }

  Widget _buildTypeCard({required String title, required String subtitle, required IconData icon, required ListingType type, required bool isSelected, required Color color}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedType = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300), padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(color: isSelected ? color : Colors.grey.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: isSelected ? color : Colors.grey.shade200, width: 2)),
          child: Column(children: [Icon(icon, color: isSelected ? Colors.white : Colors.grey, size: 32), const SizedBox(height: 8), Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black87)), Text(subtitle, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white70 : Colors.grey))]),
        ),
      ),
    );
  }

  Widget _buildModernTextField({required TextEditingController controller, required String label, required String hint, required IconData icon, int maxLines = 1, int? maxLength}) {
    return TextFormField(
      controller: controller, maxLines: maxLines, maxLength: maxLength,
      validator: (v) => v!.isEmpty ? "Boş bırakılamaz" : null,
      decoration: InputDecoration(labelText: label, hintText: hint, prefixIcon: Icon(icon), filled: true, fillColor: Colors.grey.shade50, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
    );
  }
}
