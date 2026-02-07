import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  
  LatLng _selectedLocation = const LatLng(39.9334, 32.8597); 
  late ListingType _selectedType;
  int _points = 10;
  bool _isLoading = false;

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

        await DatabaseService().createListing(listing);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("İlan yayınlandı!")));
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.existingListing == null ? "Yeni İlan Ver" : "Düzenle")),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              height: 250,
              child: GoogleMap(
                initialCameraPosition: CameraPosition(target: _selectedLocation, zoom: 14),
                onTap: (latLng) => setState(() => _selectedLocation = latLng),
                markers: { Marker(markerId: const MarkerId("selected"), position: _selectedLocation) },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    DropdownButtonFormField<ListingType>(
                      initialValue: _selectedType,
                      decoration: const InputDecoration(labelText: "İlan Türü", border: OutlineInputBorder()),
                      items: const [
                        DropdownMenuItem(
                          value: ListingType.offering, 
                          child: Text("İyilik Teklifi (Yapacağım)")
                        ),
                        DropdownMenuItem(
                          value: ListingType.request, 
                          child: Text("Yardım İsteği (İhtiyacım Var)")
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedType = v!),
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: "Başlık", border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? "Zorunlu" : null,
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: _descController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: "Açıklama", border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? "Zorunlu" : null,
                    ),
                    const SizedBox(height: 15),
                    Row(children: [const Icon(Icons.stars, color: Colors.orange), const SizedBox(width: 10), Text("Puan: $_points KP")]),
                    Slider(
                      value: _points.toDouble(),
                      min: 5, max: 100, divisions: 19,
                      label: "$_points",
                      onChanged: (v) => setState(() => _points = v.toInt()),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _submit, style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(16), backgroundColor: const Color(0xFF2A9D8F), foregroundColor: Colors.white), child: const Text("YAYINLA"))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}