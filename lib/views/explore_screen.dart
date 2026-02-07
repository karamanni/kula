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
  double _maxDistance = 50.0; // Varsayılan filtre mesafesi (km)
  Position? _userPosition;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _getUserLocation();
  }

  // Kullanıcının anlık konumunu al
  Future<void> _getUserLocation() async {
    try {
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
      appBar: AppBar(
        toolbarHeight: 80, // Arama çubuğu için biraz daha yer açtık
        title: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF4F6F8), // Hafif gri modern zemin
            borderRadius: BorderRadius.circular(15),
          ),
          child: TextField(
            decoration: const InputDecoration(
              hintText: "Ne arıyorsunuz?",
              border: InputBorder.none,
              prefixIcon: Icon(Icons.search, color: Colors.grey),
              contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              filled: false, // Container rengini kullanıyoruz
            ),
            onChanged: (val) => setState(() => searchQuery = val.toLowerCase()),
          ),
        ),
        actions: [
          // Modern Filtre Butonu
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF2A9D8F).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.tune, color: Color(0xFF2A9D8F)),
                onPressed: _showDistanceFilter,
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorColor: const Color(0xFF2A9D8F),
          labelColor: const Color(0xFF2A9D8F),
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: "Teklifler"),
            Tab(text: "Talepler"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFilteredList(ListingType.offering),
          _buildFilteredList(ListingType.request),
        ],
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

        // FİLTRELEME MANTIĞI (Senin kodunla aynı)
        final filteredList = snapshot.data!.where((l) {
          final bool matchesType = l.type == type && l.status == ListingStatus.open;
          
          final bool matchesSearch = l.title.toLowerCase().contains(searchQuery) || 
                                     l.description.toLowerCase().contains(searchQuery);
          
          bool matchesDistance = true;
          if (_userPosition != null && (l.latitude != 0.0 && l.longitude != 0.0)) {
            double distanceInMeters = Geolocator.distanceBetween(
              _userPosition!.latitude, 
              _userPosition!.longitude, 
              l.latitude, 
              l.longitude
            );
            matchesDistance = (distanceInMeters / 1000) <= _maxDistance;
          }

          return matchesType && matchesSearch && matchesDistance;
        }).toList();

        if (filteredList.isEmpty) {
          return const Center(child: Text("Aranan kriterlerde ilan bulunamadı."));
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

  // MODERN KART TASARIMI
  Widget _modernListingCard(ListingModel item) {
    final bool isOffering = item.type == ListingType.offering;
    
    // Mesafe Hesapla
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
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 15, offset: const Offset(0, 5)),
          ],
        ),
        child: Column(
          children: [
            // KART BAŞLIĞI (Renkli Şerit)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isOffering 
                    ? const Color(0xFF2A9D8F).withValues(alpha: 0.1) // Teal (Teklif)
                    : const Color(0xFFE9C46A).withValues(alpha: 0.1), // Hardal (Talep)
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: Icon(
                      isOffering ? Icons.volunteer_activism : Icons.handshake, 
                      size: 20,
                      color: isOffering ? const Color(0xFF2A9D8F) : const Color(0xFFE9C46A)
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isOffering ? "İyilik Teklifi" : "Yardım İsteği",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isOffering ? const Color(0xFF2A9D8F) : const Color(0xFFE9C46A),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.stars, size: 14, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text("${item.points} KP", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.orange)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            
            // KART İÇERİĞİ
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title, 
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653))
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.description, 
                    maxLines: 2, 
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[600], height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  
                  // ALT BİLGİ (Mesafe ve Detay)
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: Colors.grey[400]),
                      const SizedBox(width: 4),
                      Text(
                        km != null ? "${km.toStringAsFixed(1)} km uzakta" : "Konum yok",
                        style: TextStyle(color: Colors.grey[500], fontSize: 12),
                      ),
                      const Spacer(),
                      Text(
                        "Detayları Gör",
                        style: TextStyle(
                          color: isOffering ? const Color(0xFF2A9D8F) : const Color(0xFFE9C46A),
                          fontWeight: FontWeight.bold,
                          fontSize: 13
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_ios, size: 12, color: isOffering ? const Color(0xFF2A9D8F) : const Color(0xFFE9C46A)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // BOŞ DURUM GÖRÜNÜMÜ
  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 10),
          const Text("Henüz bir ilan bulunmuyor.", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  // MODERN MESAFE FİLTRESİ (BottomSheet)
  void _showDistanceFilter() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Mesafe Filtresi", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  Text("${_maxDistance.toInt()} km", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2A9D8F), fontSize: 18)),
                ],
              ),
              const SizedBox(height: 20),
              Slider(
                value: _maxDistance,
                min: 1, max: 200, divisions: 20,
                activeColor: const Color(0xFF2A9D8F),
                inactiveColor: Colors.grey[200],
                onChanged: (v) {
                  setDialogState(() => _maxDistance = v);
                  setState(() => _maxDistance = v);
                },
              ),
              const SizedBox(height: 10),
              const Text("Yakınındaki ilanları görmek için mesafeyi azalt, daha fazlası için arttır.", style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2A9D8F),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: const Text("UYGULA", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}