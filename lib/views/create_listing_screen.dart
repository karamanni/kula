import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';
// Harita dokunmatik sorununu çözmek için bu iki kütüphane şart:
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import '../models/listing_model.dart';
import '../services/database_service.dart';
import 'main_navigation_screen.dart';

class CreateListingScreen extends StatefulWidget {
  final ListingModel? existingListing;
  const CreateListingScreen({super.key, this.existingListing});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  
  LatLng _selectedLocation = const LatLng(39.9334, 32.8597); // Varsayılan: Ankara
  late ListingType _selectedType;
  int _points = 10;
  bool _isLoading = false;
  GoogleMapController? _mapController;

  // Modern Renkler
  final Color _tealColor = const Color(0xFF2A9D8F);
  final Color _mustardColor = const Color(0xFFE9C46A);

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.existingListing?.title ?? "");
    _descController = TextEditingController(text: widget.existingListing?.description ?? "");
    _selectedType = widget.existingListing?.type ?? ListingType.offering;
    _points = widget.existingListing?.points ?? 10;
    
    if (widget.existingListing != null) {
      _selectedLocation = LatLng(widget.existingListing!.latitude, widget.existingListing!.longitude);
    } else {
      _determinePosition();
    }
  }

  Future<void> _determinePosition() async {
    try {
      Position position = await Geolocator.getCurrentPosition();
      if(mounted) {
        setState(() => _selectedLocation = LatLng(position.latitude, position.longitude));
        _mapController?.animateCamera(CameraUpdate.newLatLng(_selectedLocation));
      }
    } catch (e) {
      debugPrint("Konum alınamadı: $e");
    }
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final listing = ListingModel(
          id: widget.existingListing?.id ?? const Uuid().v4(),
          ownerId: FirebaseAuth.instance.currentUser!.uid,
          type: _selectedType,
          title: _titleController.text,
          description: _descController.text,
          points: _points,
          latitude: _selectedLocation.latitude,
          longitude: _selectedLocation.longitude,
          status: widget.existingListing?.status ?? ListingStatus.open,
          createdAt: widget.existingListing?.createdAt ?? DateTime.now(),
        );

        if (widget.existingListing == null) {
          await DatabaseService().createListing(listing);
        } else {
          await DatabaseService().updateListing(listing);
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("İlan başarıyla yayınlandı!")));
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
            (route) => false,
          );
        }
      } catch (e) {
        if(mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isOffering = _selectedType == ListingType.offering;
    final Color activeColor = isOffering ? _tealColor : _mustardColor;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.existingListing == null ? "İlan Oluştur" : "İlanı Düzenle"),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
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
                    // 1. TÜR SEÇİMİ (Renkli Butonlar)
                    const Text("Ne yapmak istiyorsun?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildTypeCard(
                          title: "Destek Ol",
                          subtitle: "Vereceğim",
                          icon: Icons.volunteer_activism,
                          type: ListingType.offering,
                          isSelected: isOffering,
                          color: _tealColor,
                        ),
                        const SizedBox(width: 12),
                        _buildTypeCard(
                          title: "Yardım İste",
                          subtitle: "Arıyorum",
                          icon: Icons.handshake,
                          type: ListingType.request,
                          isSelected: !isOffering,
                          color: _mustardColor,
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    // 2. BAŞLIK VE AÇIKLAMA
                    _buildModernTextField(
                      controller: _titleController,
                      label: "İlan Başlığı",
                      hint: "Örn: Matematik dersi verebilirim",
                      icon: Icons.title,
                    ),
                    const SizedBox(height: 20),
                    _buildModernTextField(
                      controller: _descController,
                      label: "Açıklama",
                      hint: "Detayları buraya yaz...",
                      icon: Icons.description_outlined,
                      maxLines: 4,
                    ),

                    const SizedBox(height: 30),

                    // 3. PUAN
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("İyilik Puanı (KP)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: activeColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                          child: Text("$_points KP", style: TextStyle(fontWeight: FontWeight.bold, color: activeColor)),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: activeColor,
                        thumbColor: activeColor,
                        overlayColor: activeColor.withValues(alpha: 0.2),
                        inactiveTrackColor: Colors.grey.shade200,
                      ),
                      child: Slider(
                        value: _points.toDouble(),
                        min: 5, max: 100, divisions: 19,
                        onChanged: (v) => setState(() => _points = v.toInt()),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // 4. KONUM SEÇİMİ (DÜZELTİLDİ: Hareketli Harita)
                    const Text("Konum İşaretle", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Container(
                      height: 250, // Haritayı biraz daha büyüttük kullanım rahat olsun
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Stack(
                          children: [
                            GoogleMap(
                              initialCameraPosition: CameraPosition(target: _selectedLocation, zoom: 14),
                              onMapCreated: (c) => _mapController = c,
                              onTap: (latLng) => setState(() => _selectedLocation = latLng),
                              markers: { Marker(markerId: const MarkerId("selected"), position: _selectedLocation) },
                              
                              // --- KRİTİK AYARLAR ---
                              // Bu ayarlar haritanın sayfa kaydırmasından etkilenmemesini sağlar
                              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                                Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
                              },
                              zoomControlsEnabled: true,
                              zoomGesturesEnabled: true,
                              scrollGesturesEnabled: true,
                              myLocationButtonEnabled: false,
                            ),
                            Positioned(
                              bottom: 10,
                              left: 10,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 50), // Zoom butonlarının üstüne çıkması için
                                child: FloatingActionButton.small(
                                  backgroundColor: Colors.white,
                                  onPressed: _determinePosition,
                                  child: const Icon(Icons.my_location, color: Colors.black87),
                                ),
                              ),
                            ),
                            Center(child: Icon(Icons.location_on, size: 40, color: activeColor.withValues(alpha: 0.5))),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text("Haritaya dokunarak konumu değiştirebilirsin.", style: TextStyle(color: Colors.grey, fontSize: 12)),

                    const SizedBox(height: 40),

                    // 5. YAYINLA BUTONU
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: activeColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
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

  Widget _buildTypeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required ListingType type,
    required bool isSelected,
    required Color color,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedType = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? color : Colors.grey.shade200,
              width: 2,
            ),
            boxShadow: isSelected 
              ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))] 
              : [],
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? Colors.white : Colors.grey, size: 32),
              const SizedBox(height: 8),
              Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black87)),
              Text(subtitle, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white70 : Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: (v) => v!.isEmpty ? "Lütfen bu alanı doldurun" : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        alignLabelWithHint: true,
        prefixIcon: maxLines > 1 
            ? Padding(padding: const EdgeInsets.only(bottom: 60), child: Icon(icon, color: Colors.grey)) 
            : Icon(icon, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: const Color(0xFF2A9D8F), width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    );
  }
}