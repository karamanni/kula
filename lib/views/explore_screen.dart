import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  
  double _sliderValue = 20.0; 
  double _radiusInKm = 50.0;
  
  Position? _userPosition;
  bool _isVotingLocal = false;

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

  // 🟢 KULLANILMAYAN FONKSİYON 1 (ARTIK KULLANILIYOR)
  Color _getListingCardColor(ListingModel l) {
    int neg = l.negativeVotes;
    int pos = l.toMap()['positiveVotes'] ?? 0;
    double netScore = neg - (pos / 3);
    if (netScore >= 2) return const Color(0xFFFFF5F2); // Riskli (Kırmızımsı)
    if (netScore >= 1) return const Color(0xFFFFFBEB); // Şüpheli (Sarımsı)
    return Colors.white; // Normal
  }

  String _getTimeAgo(DateTime dateTime) {
    final Duration diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 60) return "${diff.inMinutes} dk önce";
    if (diff.inHours < 24) return "${diff.inHours} saat önce";
    return "${diff.inDays} gün önce";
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
          itemBuilder: (context, index) => _modernListingCard(filteredList[index]),
        );
      },
    );
  }

  Widget _modernListingCard(ListingModel l) {
    final bool isOffering = l.type == ListingType.offering;
    final Color themeColor = isOffering ? _tealColor : _mustardColor;
    
    // 🟢 DÜZELTME 1: _getListingCardColor BURADA KULLANILDI
    final Color cardBgColor = _getListingCardColor(l);
    
    double? dist;
    if (_userPosition != null && l.latitude != 0.0) {
      dist = Geolocator.distanceBetween(_userPosition!.latitude, _userPosition!.longitude, l.latitude, l.longitude) / 1000;
    }

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: cardBgColor, // 🟢 Renk atandı
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.04), blurRadius: 15, offset: const Offset(0, 5))],
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          children: [
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: themeColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50, 
                      borderRadius: BorderRadius.circular(16),
                      
                    ),
                    child: l.imageUrls.isNotEmpty ? AspectRatio(aspectRatio: 1, child: Image.network(l.imageUrls.first, fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(color: Colors.grey[200], child: const Icon(Icons.broken_image, color: Colors.grey)))) : Icon(isOffering ? Icons.volunteer_activism : Icons.handshake, color: themeColor.withValues(alpha:0.3), size: 30),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: themeColor.withValues(alpha:0.1), borderRadius: BorderRadius.circular(6)),
                              child: Text(isOffering ? "TEKLİF" : "TALEP", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: themeColor)),
                            ),
                            const SizedBox(width: 8),
                            Text("${l.points} KP", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.orange, fontSize: 13)),
                            const Spacer(),
                            // 🟢 DÜZELTME 2: _buildInteractiveVotePanel BURAYA EKLENDİ
                            _buildInteractiveVotePanel(l),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
                        const SizedBox(height: 4),
                        Text(l.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade600, fontSize: 12, height: 1.4)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined, size: 12, color: Colors.grey.shade400),
                            const SizedBox(width: 4),
                            Text(dist != null ? "${dist.toStringAsFixed(1)} km" : "Konum yok", style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                            const Spacer(),
                            Text(_getTimeAgo(l.createdAt), style: TextStyle(color: Colors.grey.shade400, fontSize: 11)),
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

  // 🟢 KULLANILMAYAN FONKSİYON 2 (ARTIK KULLANILIYOR)
  Widget _buildInteractiveVotePanel(ListingModel l) {
    final currentUser = FirebaseAuth.instance.currentUser;
    int pos = l.toMap()['positiveVotes'] ?? 0;
    int neg = l.negativeVotes;
    bool alreadyVoted = l.votersWhoReported.contains(currentUser?.uid);

    if (currentUser == null || currentUser.uid == l.ownerId) {
      return Text("👍 $pos  👎 $neg", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey));
    }

    // Küçük, şık bir oylama paneli
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _voteIcon(Icons.thumb_up_alt_rounded, pos, Colors.green, !alreadyVoted, () => _handleVote(l, true)),
          Container(width: 1, height: 12, color: Colors.grey.shade300, margin: const EdgeInsets.symmetric(horizontal: 6)),
          _voteIcon(Icons.report_gmailerrorred_rounded, neg, Colors.red, !alreadyVoted, () => _handleVote(l, false)),
        ],
      ),
    );
  }

  Widget _voteIcon(IconData icon, int count, Color color, bool active, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: active ? onTap : null,
      child: Row(
        children: [
          Icon(icon, size: 14, color: active ? color.withValues(alpha:0.7) : Colors.grey.shade300),
          const SizedBox(width: 2),
          Text(count.toString(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: active ? Colors.black87 : Colors.grey.shade400)),
        ],
      ),
    );
  }

  Future<void> _handleVote(ListingModel l, bool isPos) async {
    if (_isVotingLocal) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    if (!isPos) {
      _showReportOptions(l, uid);
    } else {
      setState(() => _isVotingLocal = true);
      await DatabaseService().submitTrustVote(listing: l, voterId: uid, isPositive: true);
      if (mounted) setState(() => _isVotingLocal = false);
    }
  }

  void _showReportOptions(ListingModel l, String uid) {
    final reasons = ["Sahte İlan", "Yanıltıcı Konum", "Yanıltıcı Puan", "İçerik Uygunsuz"];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: reasons.map((r) => ListTile(
            title: Text(r),
            onTap: () async {
              Navigator.pop(ctx);
              setState(() => _isVotingLocal = true);
              await DatabaseService().submitTrustVote(listing: l, voterId: uid, isPositive: false, reason: r);
              if (mounted) setState(() => _isVotingLocal = false);
            },
          )).toList(),
        ),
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



