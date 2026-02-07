import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  String searchQuery = "";
  double _maxDistance = 50.0;
  Position? _userPosition;

  // Tema Renkleri
  final Color _tealColor = const Color(0xFF2A9D8F);
  final Color _mustardColor = const Color(0xFFE9C46A);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    try {
      // İzin kontrolünü buraya eklemek iyi olabilir ama şimdilik senin kodunu koruyoruz
      const settings = LocationSettings(accuracy: LocationAccuracy.low);
      Position position = await Geolocator.getCurrentPosition(locationSettings: settings);
      
      if (mounted) {
        setState(() => _userPosition = position);
      }
    } catch (e) {
      debugPrint("Konum alınamadı: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      // NestedScrollView: Arama çubuğu gizlenirken TabBar'ın yapışmasını sağlar
      body: NestedScrollView(
        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          return <Widget>[
            SliverAppBar(
              title: const Text("Keşfet", style: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.bold)),
              centerTitle: false,
              backgroundColor: Colors.white,
              elevation: 0,
              pinned: true, // Yukarı yapışması için
              floating: true,
              forceElevated: innerBoxIsScrolled,
              bottom: TabBar(
                controller: _tabController,
                labelColor: _tealColor,
                unselectedLabelColor: Colors.grey,
                indicatorColor: _tealColor,
                indicatorWeight: 3,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                tabs: const [
                  Tab(text: "Teklifler"),
                  Tab(text: "Talepler"),
                ],
              ),
            ),
          ];
        },
        body: Column(
          children: [
            // ARAMA ÇUBUĞU (Listenin üstünde sabit değil, içerikle kayar)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (val) => setState(() => searchQuery = val.toLowerCase()),
                      decoration: InputDecoration(
                        hintText: "Ne arıyorsunuz?",
                        prefixIcon: const Icon(Icons.search, color: Colors.grey),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Filtre Butonu
                  InkWell(
                    onTap: _showDistanceFilter,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _tealColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _tealColor.withValues(alpha: 0.2)),
                      ),
                      child: Icon(Icons.tune, color: _tealColor),
                    ),
                  ),
                ],
              ),
            ),
            
            // LİSTELER (TabBar View)
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildFilteredList(ListingType.offering),
                  _buildFilteredList(ListingType.request),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilteredList(ListingType type) {
    return StreamBuilder<List<ListingModel>>(
      stream: DatabaseService().getListings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _emptyState();
        }

        // FİLTRELEME
        final filteredList = snapshot.data!.where((l) {
          final bool matchesType = l.type == type && l.status == ListingStatus.open;
          final bool matchesSearch = l.title.toLowerCase().contains(searchQuery) || 
                                     l.description.toLowerCase().contains(searchQuery);
          
          bool matchesDistance = true;
          if (_userPosition != null && (l.latitude != 0.0 && l.longitude != 0.0)) {
            double distanceInMeters = Geolocator.distanceBetween(
              _userPosition!.latitude, _userPosition!.longitude, 
              l.latitude, l.longitude
            );
            matchesDistance = (distanceInMeters / 1000) <= _maxDistance;
          }

          return matchesType && matchesSearch && matchesDistance;
        }).toList();

        if (filteredList.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.filter_list_off, size: 60, color: Colors.grey.shade300),
                const SizedBox(height: 10),
                const Text("Kriterlere uygun ilan yok", style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredList.length,
          itemBuilder: (context, index) {
            return _modernListingCard(filteredList[index]);
          },
        );
      },
    );
  }

  // YENİLENMİŞ MODERN KART
  Widget _modernListingCard(ListingModel item) {
    final bool isOffering = item.type == ListingType.offering;
    final Color themeColor = isOffering ? _tealColor : _mustardColor;
    
    // Mesafe
    double? km;
    if (_userPosition != null && item.latitude != 0.0) {
      km = Geolocator.distanceBetween(
        _userPosition!.latitude, _userPosition!.longitude, 
        item.latitude, item.longitude
      ) / 1000;
    }

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: item))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            // ÜST KISIM: Renkli Şerit ve İkon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                color: themeColor.withValues(alpha: 0.08),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Icon(
                    isOffering ? Icons.volunteer_activism : Icons.back_hand, 
                    size: 18, 
                    color: themeColor
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isOffering ? "DESTEK OLUYOR" : "DESTEK ARIYOR",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: themeColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  // Puan Rozeti
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.stars, size: 14, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text("${item.points} KP", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.orange)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            
            // İÇERİK
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sol Taraf: Görsel (Varsa) veya İkon
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      image: item.imageUrls.isNotEmpty 
                        ? DecorationImage(image: NetworkImage(item.imageUrls.first), fit: BoxFit.cover)
                        : null,
                    ),
                    child: item.imageUrls.isEmpty 
                        ? Icon(Icons.category, color: Colors.grey.shade400) 
                        : null,
                  ),
                  const SizedBox(width: 16),
                  
                  // Sağ Taraf: Yazılar
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title, 
                          maxLines: 1, 
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF264653))
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.description, 
                          maxLines: 2, 
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.3),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.location_on, size: 14, color: Colors.grey.shade400),
                            const SizedBox(width: 4),
                            Text(
                              km != null ? "${km.toStringAsFixed(1)} km" : "Uzaklık bilinmiyor",
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey.shade200),
          const SizedBox(height: 16),
          const Text("Henüz bir ilan bulunmuyor.", style: TextStyle(color: Colors.grey, fontSize: 16)),
        ],
      ),
    );
  }

  // FİLTRE PENCERESİ (BottomSheet)
  void _showDistanceFilter() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Mesafe Filtresi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: _tealColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                    child: Text("${_maxDistance.toInt()} km", style: TextStyle(fontWeight: FontWeight.bold, color: _tealColor)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: _tealColor,
                  thumbColor: _tealColor,
                  overlayColor: _tealColor.withValues(alpha: 0.2),
                ),
                child: Slider(
                  value: _maxDistance,
                  min: 1, max: 100, divisions: 20,
                  onChanged: (v) {
                    setDialogState(() => _maxDistance = v);
                    setState(() => _maxDistance = v);
                  },
                ),
              ),
              const SizedBox(height: 12),
              Text("Şu an ${_maxDistance.toInt()} km çapındaki ilanları görüyorsunuz.", style: const TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _tealColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("Filtreyi Uygula", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}