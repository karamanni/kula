import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
import '../views/listing_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  String searchQuery = "";
  
  double _sliderValue = 20.0; 
  double _radiusInKm = 50.0;
  
  Position? _userPosition;

  final Color _tealColor = const Color(0xFF2A9D8F);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    try {
      const settings = LocationSettings(accuracy: LocationAccuracy.low);
      Position position = await Geolocator.getCurrentPosition(locationSettings: settings);
      if (mounted) setState(() => _userPosition = position);
    } catch (e) {
      debugPrint("Konum alınamadı: $e");
    }
  }

  double _calculateRadius(double val) {
    if (val <= 10) return val / 1;                 
    if (val <= 19) return ((val - 10) * 10) + 10;  
    if (val <= 28) return ((val - 19) * 100) + 100;
    return 20000.0; 
  }

  // --- Helper Methods Inlined from ModernListingCard ---
  String _getTimeAgo(DateTime dateTime) {
    final Duration diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 60) return "${diff.inMinutes} dk önce";
    if (diff.inHours < 24) return "${diff.inHours} saat önce";
    return "${diff.inDays} gün önce";
  }

  String _getDistanceInfo(ListingModel listing) {
    if (_userPosition == null || listing.latitude == 0) return "Konum yok";
    double dist = Geolocator.distanceBetween(
      _userPosition!.latitude, 
      _userPosition!.longitude, 
      listing.latitude, 
      listing.longitude
    ) / 1000;
    
    String action = listing.type == ListingType.offering ? "destek oluyor" : "yardım arıyor";
    return "${dist.toStringAsFixed(1)}km uzaktan bir komşun $action";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: NestedScrollView(
        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          return <Widget>[
            SliverAppBar(
              title: const Text("Keşfet", style: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.w900, fontSize: 24)),
              centerTitle: false,
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              elevation: 0,
              pinned: true,
              floating: true,
              forceElevated: innerBoxIsScrolled,
              bottom: TabBar(
                controller: _tabController,
                labelColor: _tealColor,
                unselectedLabelColor: Colors.grey.shade400,
                indicatorColor: _tealColor,
                indicatorWeight: 3,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                indicatorSize: TabBarIndicatorSize.label,
                tabs: const [Tab(text: "Teklifler"), Tab(text: "Talepler")],
              ),
            ),
          ];
        },
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F6F8),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TextField(
                        onChanged: (val) => setState(() => searchQuery = val.toLowerCase()),
                        decoration: InputDecoration(
                          hintText: "İyilik veya ihtiyaç ara...",
                          hintStyle: TextStyle(color: Colors.grey.shade500),
                          prefixIcon: Icon(Icons.search_rounded, color: Colors.grey.shade600),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: _showDistanceFilter,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Icon(Icons.tune_rounded, color: _tealColor),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildFilteredList(ListingType.offering),
                  _buildFilteredList(ListingType.seeking),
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
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final filteredList = snapshot.data!.where((l) {
          final bool matchesType = l.type == type && l.status == ListingStatus.open;
          final bool matchesSearch = l.title.toLowerCase().contains(searchQuery) || l.description.toLowerCase().contains(searchQuery);
          
          bool matchesDistance = true;
          if (_userPosition != null && (l.latitude != 0.0)) {
            double dist = Geolocator.distanceBetween(_userPosition!.latitude, _userPosition!.longitude, l.latitude, l.longitude) / 1000;
            if (_radiusInKm < 15000) matchesDistance = dist <= _radiusInKm;
          }
          return matchesType && matchesSearch && matchesDistance;
        }).toList();

        if (filteredList.isEmpty) return _emptyState();

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredList.length,
          itemBuilder: (context, index) {
            return _buildModernListingCard(filteredList[index]);
          },
        );
      },
    );
  }

  // 🟢 INLINED MODERN CARD DESIGN FOR EXPLORE SCREEN
  Widget _buildModernListingCard(ListingModel listing) {
    final bool isOffering = listing.type == ListingType.offering;
    final Color themeColor = isOffering ? const Color(0xFF2A9D8F) : const Color(0xFFE9C46A);

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: listing))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.05), blurRadius: 10, offset: const Offset(0, 4))],
          border: Border.all(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // TOP SECTION: IMAGE & CONTENT
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. IMAGE & BADGE
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 100, height: 100,
                          color: Colors.grey.shade100,
                          child: listing.imageUrls.isNotEmpty 
                            ? Image.network(
                                listing.imageUrls.first, 
                                fit: BoxFit.cover,
                                errorBuilder: (c,e,s) => Icon(isOffering ? Icons.volunteer_activism : Icons.handshake, color: themeColor.withValues(alpha:0.5), size: 40)
                              )
                            : Icon(isOffering ? Icons.volunteer_activism : Icons.handshake, color: themeColor.withValues(alpha:0.5), size: 40),
                        ),
                      ),
                      Positioned(
                        top: 0, left: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: themeColor,
                            borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomRight: Radius.circular(8)),
                          ),
                          child: Text(
                            isOffering ? "TEKLİF" : "TALEP",
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  
                  // 2. CONTENT
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.title, 
                          maxLines: 1, 
                          overflow: TextOverflow.ellipsis, 
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF264653))
                        ),
                        const SizedBox(height: 4),
                        Text(
                          listing.description, 
                          maxLines: 2, 
                          overflow: TextOverflow.ellipsis, 
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.3)
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.history, size: 12, color: Colors.grey.shade400),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                "${_getTimeAgo(listing.createdAt)} • ${_getDistanceInfo(listing)}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // FOOTER STRIP
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.grey.shade50, border: Border(top: BorderSide(color: Colors.grey.shade100))),
              child: Row(
                children: [
                  // OWNER PROFILE
                  FutureBuilder(
                    future: DatabaseService().getUser(listing.ownerId),
                    builder: (context, snapshot) {
                      final user = snapshot.data;
                      return Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.grey.shade300,
                            backgroundImage: user?.profileImageUrl != null ? NetworkImage(user!.profileImageUrl!) : null,
                            child: user?.profileImageUrl == null ? const Icon(Icons.person, size: 16, color: Colors.white) : null,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            user?.displayName?.split(' ')[0] ?? "Kullanıcı",
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF264653)),
                          ),
                        ],
                      );
                    }
                  ),
                  
                  const Spacer(),

                  // POINTS & VOTING
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.orange.withValues(alpha:0.1), borderRadius: BorderRadius.circular(8)),
                    child: Text("${listing.points} KP", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.orange)),
                  ),
                  const SizedBox(width: 8),
                  _buildMiniVotePanel(listing),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniVotePanel(ListingModel listing) {
    int pos = listing.toMap()['positiveVotes'] ?? 0;
    int neg = listing.negativeVotes;
    
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Row(
        children: [
          const Icon(Icons.thumb_up_alt_rounded, size: 14, color: Colors.green),
          const SizedBox(width: 2),
          Text("$pos", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(width: 6),
          const Icon(Icons.thumb_down_alt_rounded, size: 14, color: Colors.redAccent),
          const SizedBox(width: 2),
          Text("$neg", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.search_off, size: 80, color: Colors.grey.shade200), const SizedBox(height: 16), const Text("Henüz bir ilan bulunmuyor.", style: TextStyle(color: Colors.grey, fontSize: 16))]));
  }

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Mesafe Filtresi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: _tealColor.withValues(alpha:0.1), borderRadius: BorderRadius.circular(20)),
                    child: Text(_radiusInKm >= 15000 ? "Tüm Dünya" : "${_radiusInKm.toInt()} km", style: TextStyle(fontWeight: FontWeight.bold, color: _tealColor)),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Slider(
                value: _sliderValue, min: 1, max: 30, divisions: 30,
                activeColor: _tealColor,
                onChanged: (v) {
                  setDialogState(() {
                    _sliderValue = v;
                    _radiusInKm = _calculateRadius(v);
                  });
                  setState(() {
                    _sliderValue = v;
                    _radiusInKm = _calculateRadius(v);
                  });
                },
              ),
              const SizedBox(height: 12),
              const Text("Kaydırarak çevrendeki ilanların kapsamını belirle.", style: TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 32),
              SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: _tealColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: const Text("Uygula", style: TextStyle(fontWeight: FontWeight.bold)))),
            ],
          ),
        ),
      ),
    );
  }
}
