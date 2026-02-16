import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import '../models/user_model.dart';
import '../models/listing_model.dart';
import '../providers/listing_provider.dart';
import '../views/public_profile_screen.dart';
import '../views/listing_detail_screen.dart'; 
import '../views/leaderboard_screen.dart';
import '../views/explore_screen.dart';
import '../services/database_service.dart';

class CommunityHubWidget extends StatefulWidget {
  const CommunityHubWidget({super.key});

  @override
  State<CommunityHubWidget> createState() => _CommunityHubWidgetState();
}

class _CommunityHubWidgetState extends State<CommunityHubWidget> {
  double _sliderValue = 10.0; 
  double _radiusInKm = 1.0;  
  int _selectedCategoryIndex = 0;
  final List<String> _categories = ["Kula Bilgeleri", "İyilik Elçileri", "Kula Yıldızları"];
  final String _adminEmail = "karamanni@gmail.com";
  Position? _currentUserPosition;
  bool _isVotingLocal = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
      if (mounted) {
        setState(() => _currentUserPosition = position);
      }
    } catch (e) {
      debugPrint("Konum hatası: $e");
    }
  }

  double _calculateRadius(double val) {
    if (val <= 10) return val / 10;
    if (val <= 19) return (val - 10) + 1;
    if (val <= 28) return ((val - 19) * 10) + 20;
    if (val <= 37) return ((val - 28) * 100) + 200;
    return 20000.0;
  }

  String _getHeroTitle() {
    if (_radiusInKm <= 0.5) return "Sokak Kahramanları";
    if (_radiusInKm <= 2) return "Mahalle Kahramanları";
    if (_radiusInKm <= 20) return "İlçe Kahramanları";
    if (_radiusInKm <= 100) return "Şehrin Kahramanları";
    if (_radiusInKm <= 500) return "Bölge Kahramanları";
    if (_radiusInKm <= 1500) return "Türkiye'nin Kahramanları 🇹🇷";
    return "Dünya Kahramanları 🌍";
  }

  String _getTimeAgo(DateTime dateTime) {
    final Duration diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 60) return "${diff.inMinutes} dk önce";
    if (diff.inHours < 24) return "${diff.inHours} saat önce";
    if (diff.inDays < 7) return "${diff.inDays} gün önce";
    return "${(diff.inDays / 7).floor()} hafta önce";
  }

  String _getSocialDist(double lat, double lon, ListingType type) {
    String act = type == ListingType.offering ? "destek oluyor" : "yardım bekliyor";
    if (_currentUserPosition == null) return "Bir Kula gönüllüsü $act";
    double dist = Geolocator.distanceBetween(_currentUserPosition!.latitude, _currentUserPosition!.longitude, lat, lon);
    String distText = dist < 1000 ? "${dist.toInt()}m" : "${(dist / 1000).toStringAsFixed(1)}km";

    if (dist <= 150) return "$distText yakında, sokak komşun $act";
    if (dist <= 500) return "$distText mesafede, yakın komşun $act";
    if (dist <= 1500) return "$distText uzakta, mahallelin $act";
    if (dist <= 5000) return "$distText ötede, semtlin $act";
    return "$distText mesafede, bir hemşehrin $act";
  }

  Color _getListingCardColor(ListingModel l) {
    int neg = l.negativeVotes;
    int pos = l.toMap()['positiveVotes'] ?? 0;
    double netScore = neg - (pos / 3);
    if (netScore >= 2) return const Color(0xFFFFF5F2); 
    if (netScore >= 1) return const Color(0xFFFFFBEB); 
    return const Color(0xFFF8F9FA); 
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF264653).withValues(alpha:0.06), 
            blurRadius: 30, 
            offset: const Offset(0, 10)
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. ÜST KISIM: FİLTRE VE BAŞLIK
          Text("Kula Çevresi", style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildDistanceSlider(),
          
          const SizedBox(height: 24),

          // 2. KAHRAMANLAR BÖLÜMÜ
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_getHeroTitle(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF264653))),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LeaderboardScreen(initialIndex: _selectedCategoryIndex))),
                child: const Text("Tümü", style: TextStyle(color: Color(0xFF2A9D8F), fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildCategoryTabs(),
          const SizedBox(height: 40), 
          _buildPodiumView(),
          const SizedBox(height: 20),
          _buildUserMotivationArea(),

          // 3. MOTİVASYON SLOGANI
          const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Divider(color: Color(0xFFF1F3F5), thickness: 1.5)),
          _buildSloganBanner(),
          const SizedBox(height: 24),

          // 4. İLANLAR BÖLÜMÜ
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Yakınlardaki İyilikler", style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF264653))),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExploreScreen())),
                child: const Row(
                  children: [
                    Text("Tümü", style: TextStyle(color: Color(0xFF2A9D8F), fontSize: 13, fontWeight: FontWeight.bold)),
                    Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF2A9D8F)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildDynamicLocalListings(), // 🟢 DÜZELTİLDİ: Sabit yükseklik kaldırıldı, akışkan yapıldı
        ],
      ),
    );
  }

  Widget _buildSloganBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFFE9C46A).withValues(alpha:0.2), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9C46A).withValues(alpha:0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded, color: Color(0xFFE76F51), size: 32),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Kürsüde Yerini Al! 🏆", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF264653))),
                SizedBox(height: 2),
                Text("Aşağıdaki ilanlara yardım et, puan topla ve kahramanlar arasına katıl.", style: TextStyle(fontSize: 11, color: Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 🟢 DÜZELTİLEN LİSTE YAPISI
  Widget _buildDynamicLocalListings() {
    return Consumer<ListingProvider>(
      builder: (context, provider, _) {
        final filteredList = provider.listings.where((l) {
          if (l.latitude == 0 || l.longitude == 0) return false;
          if (_currentUserPosition == null) return true;

          double dist = Geolocator.distanceBetween(
            _currentUserPosition!.latitude, 
            _currentUserPosition!.longitude, 
            l.latitude, 
            l.longitude
          ) / 1000;

          if (_radiusInKm >= 15000) return true;
          return dist <= _radiusInKm;
        }).toList();

        if (filteredList.isEmpty) {
          return Container(
            height: 100, 
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(16)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.location_off_rounded, color: Colors.grey),
                const SizedBox(height: 8),
                Text("${_radiusInKm < 1 ? "${(_radiusInKm * 1000).toInt()}m" : "${_radiusInKm.toInt()}km"} içinde ilan yok.", style: const TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        // 🟢 SADECE İLK 5 İLANI GÖSTER (SAYFA AKIŞINI BOZMASIN)
        final displayList = filteredList.take(5).toList();

        return ListView.builder(
          itemCount: displayList.length,
          padding: EdgeInsets.zero,
          shrinkWrap: true, // 🟢 ÖNEMLİ: Kendi içeriği kadar yer kaplar
          physics: const NeverScrollableScrollPhysics(), // 🟢 ÖNEMLİ: Ana sayfanın scroll'unu kullanır
          itemBuilder: (context, index) {
            final l = displayList[index];
            return GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getListingCardColor(l),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: l.negativeVotes > 0 ? Colors.orange.withValues(alpha:0.2) : Colors.grey.withValues(alpha:0.08)
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18), 
                      child: l.imageUrls.isNotEmpty 
                          ? Image.network(l.imageUrls.first, width: 80, height: 80, fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(width: 80, height: 80, color: Colors.grey[200], child: const Icon(Icons.broken_image, color: Colors.grey))) 
                          : Container(color: Colors.grey[300], width: 80, height: 80, child: const Icon(Icons.image, color: Colors.white)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis, 
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF264653))),
                              ),
                              const SizedBox(width: 8), Flexible(child: _buildInteractiveKulaBadge(l)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text("${_getTimeAgo(l.createdAt)} ${_getSocialDist(l.latitude, l.longitude, l.type)}", 
                              style: TextStyle(fontSize: 10, color: l.type == ListingType.offering ? const Color(0xFF2A9D8F) : const Color(0xFFE76F51), fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          _buildUserBadgesRow(l.ownerId),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInteractiveKulaBadge(ListingModel l) {
    final currentUser = FirebaseAuth.instance.currentUser;
    int pos = l.toMap()['positiveVotes'] ?? 0;
    int neg = l.negativeVotes;
    bool alreadyVoted = l.votersWhoReported.contains(currentUser?.uid);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFE9C46A).withValues(alpha:0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text("${l.points} KP", 
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFE76F51))),
        ),
        const SizedBox(height: 8),
        if (currentUser != null && currentUser.uid != l.ownerId)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.withValues(alpha:0.3)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.04), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _quickVoteAction(
                  icon: Icons.thumb_up_alt_rounded,
                  count: pos,
                  color: Colors.green,
                  isActive: !alreadyVoted,
                  onTap: () => _handleQuickTrustVote(l, true),
                ),
                Container(
                  width: 1.5, 
                  height: 18, 
                  color: Colors.grey.withValues(alpha:0.1), 
                  margin: const EdgeInsets.symmetric(horizontal: 8)
                ),
                _quickVoteAction(
                  icon: Icons.report_gmailerrorred_rounded,
                  count: neg,
                  color: Colors.red,
                  isActive: !alreadyVoted,
                  onTap: () => _handleQuickTrustVote(l, false),
                ),
              ],
            ),
          )
        else
           Padding(
             padding: const EdgeInsets.only(right: 4),
             child: Text("👍 $pos  👎 $neg", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
           ),
      ],
    );
  }

  Widget _quickVoteAction({required IconData icon, required int count, required Color color, required bool isActive, required VoidCallback onTap}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isActive ? onTap : null,
      child: Row(
        children: [
          Icon(
            icon, 
            size: 20, 
            color: isActive ? color.withValues(alpha:0.8) : Colors.grey.withValues(alpha:0.4)
          ),
          const SizedBox(width: 4),
          Text(
            count.toString(), 
            style: TextStyle(
              fontSize: 13, 
              fontWeight: FontWeight.bold, 
              color: isActive ? Colors.black87 : Colors.grey
            )
          ),
        ],
      ),
    );
  }

  Future<void> _handleQuickTrustVote(ListingModel l, bool isPositive) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _isVotingLocal) {
      return;
    }

    if (!isPositive) {
      _showQuickReportDialog(l, user.uid);
    } else {
      setState(() => _isVotingLocal = true);
      await DatabaseService().submitTrustVote(listing: l, voterId: user.uid, isPositive: true);
      if (mounted) {
        setState(() => _isVotingLocal = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Güvenilir bulduğun için teşekkürler!"), behavior: SnackBarBehavior.floating));
      }
    }
  }

  void _showQuickReportDialog(ListingModel l, String voterId) {
    final reasons = ["Sahte İlan", "Yanıltıcı Konum", "Yanıltıcı Puan", "İçerik Uygunsuz"];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: reasons.map((r) => ListTile(
            title: Text(r),
            onTap: () async {
              Navigator.pop(context);
              setState(() => _isVotingLocal = true);
              await DatabaseService().submitTrustVote(listing: l, voterId: voterId, isPositive: false, reason: r);
              if (mounted) {
                setState(() => _isVotingLocal = false);
              }
            },
          )).toList(),
        ),
      ),
    );
  }

  Widget _buildUserBadgesRow(String ownerId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(ownerId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox(height: 20);
        }
        final data = snapshot.data!.data() as Map<String, dynamic>?;
        if (data == null) {
          return const SizedBox.shrink();
        }

        bool isBilge = (data['kulaScore'] ?? 0) >= 100;
        bool isElci = (data['successfulHelps'] ?? 0) >= 10;
        bool isYildiz = (data['totalPoints'] ?? 0) >= 500;

        return Row(
          children: [
            if (isBilge) _buildBadgeChip("Bilge", const Color(0xFF2A9D8F), Icons.psychology),
            if (isElci) _buildBadgeChip("Elçi", const Color(0xFFE76F51), Icons.auto_awesome),
            if (isYildiz) _buildBadgeChip("Yıldız", const Color(0xFF264653), Icons.military_tech),
            if (!isBilge && !isElci && !isYildiz) 
              Text("Yeni Gönüllü 🌱", style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
          ],
        );
      },
    );
  }

  Widget _buildBadgeChip(String label, Color color, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha:0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha:0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildPodiumView() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
        }
        List<UserModel> users = snapshot.data!.docs.map((doc) => UserModel.fromMap(doc.data() as Map<String, dynamic>)).toList();
        
        // Filtreye göre Kahramanları Süz
        if (_currentUserPosition != null && _radiusInKm < 15000) {
          users = users.where((u) {
            if (u.location == null) return false;
            double d = Geolocator.distanceBetween(_currentUserPosition!.latitude, _currentUserPosition!.longitude, u.location!.latitude, u.location!.longitude);
            return (d / 1000) <= _radiusInKm;
          }).toList();
        }

        users = users.where((u) => u.email != _adminEmail).toList();

        if (_selectedCategoryIndex == 0) {
          users.sort((a, b) => b.kulaScore.compareTo(a.kulaScore));
        } else if (_selectedCategoryIndex == 1) {
          users.sort((a, b) => b.successfulHelps.compareTo(a.successfulHelps));
        } else {
          users.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));
        }

        final top3 = users.take(3).toList();

        if (top3.isEmpty) return const Center(child: Text("Bu bölgede henüz kahraman yok.", style: TextStyle(color: Colors.grey)));

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (top3.length > 1) _buildGameStylePodiumItem(top3[1], 2, const Color(0xFFC0C0C0), "🥈", 36),
            const SizedBox(width: 12), 
            if (top3.isNotEmpty) _buildGameStylePodiumItem(top3[0], 1, const Color(0xFFFFD700), "👑", 52, isFirst: true),
            const SizedBox(width: 12),
            if (top3.length > 2) _buildGameStylePodiumItem(top3[2], 3, const Color(0xFFCD7F32), "🥉", 32),
          ],
        );
      },
    );
  }

  Widget _buildGameStylePodiumItem(UserModel user, int rank, Color color, String medal, double radius, {bool isFirst = false}) {
    String rawName = user.displayName?.split(' ')[0] ?? "Kahraman";
    String displayName = rawName.length > 6 ? "${rawName.substring(0, 5)}.." : rawName;

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(uid: user.uid))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withValues(alpha:0.6), width: isFirst ? 6 : 4),
                  boxShadow: [BoxShadow(color: color.withValues(alpha:0.2), blurRadius: 20, spreadRadius: 2)],
                ),
                child: CircleAvatar(
                  radius: radius,
                  backgroundColor: Colors.white,
                  child: Text(user.displayName?[0].toUpperCase() ?? "?",
                      style: TextStyle(fontWeight: FontWeight.w900, color: const Color(0xFF264653), fontSize: radius * 0.6)),
                ),
              ),
              Positioned(
                top: isFirst ? -40 : -25,
                child: Text(medal, style: TextStyle(fontSize: isFirst ? 48 : 34)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: isFirst ? 100 : 75,
            child: Text(displayName,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: isFirst ? 14 : 12, color: const Color(0xFF264653))),
          ),
        ],
      ),
    );
  }

  Widget _buildUserMotivationArea() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }
        List<UserModel> allUsers = snapshot.data!.docs.map((doc) => UserModel.fromMap(doc.data() as Map<String, dynamic>)).toList();
        
        if (_currentUserPosition != null && _radiusInKm < 15000) {
           allUsers = allUsers.where((u) {
            if (u.location == null) return false;
            double d = Geolocator.distanceBetween(_currentUserPosition!.latitude, _currentUserPosition!.longitude, u.location!.latitude, u.location!.longitude);
            return (d / 1000) <= _radiusInKm;
          }).toList();
        }

        if (_selectedCategoryIndex == 0) {
          allUsers.sort((a, b) => b.kulaScore.compareTo(a.kulaScore));
        } else if (_selectedCategoryIndex == 1) {
          allUsers.sort((a, b) => b.successfulHelps.compareTo(a.successfulHelps));
        } else {
          allUsers.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));
        }

        int myRank = allUsers.indexWhere((u) => u.uid == currentUser.uid) + 1;
        String categoryName = _categories[_selectedCategoryIndex];
        String scope = _radiusInKm >= 15000 ? "dünya genelinde" : "bu bölgede";

        String title; String sub; IconData icon; Color accentColor;

        if (myRank == 0) { 
           title = "Sıralamaya Katıl!";
           sub = "Konumun açık değil veya bu bölgede henüz puanın yok.";
           icon = Icons.location_off;
           accentColor = Colors.grey;
        } else if (myRank == 1) {
          title = _radiusInKm >= 15000 ? "Dünya Seni Konuşuyor! 🌍" : "Zirvenin Hakimi Sensin! 👑";
          sub = "$categoryName listesinin efsanesisin. Gurur duy!";
          icon = Icons.workspace_premium;
          accentColor = const Color(0xFFFFD700);
        } else if (myRank <= 3) {
          title = "Kürsüdesin, Harikasın! ✨";
          sub = "$scope zirveye sadece bir adım kaldı. Parlamaya devam et!";
          icon = Icons.auto_graph;
          accentColor = const Color(0xFFC0C0C0);
        } else {
          title = "Şu an $scope $myRank. sıradasın";
          sub = "Küçük bir iyilik seni $categoryName kürsüsüne taşıyabilir!";
          icon = Icons.bolt;
          accentColor = const Color(0xFFE9C46A);
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF264653).withValues(alpha:0.04),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accentColor.withValues(alpha:0.3)),
          ),
          child: Row(
            children: [
              Icon(icon, color: accentColor, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF264653))),
                    const SizedBox(height: 2),
                    Text(sub, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDistanceSlider() {
    return Row(
      children: [
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(trackHeight: 4, activeTrackColor: const Color(0xFF2A9D8F), thumbColor: const Color(0xFF264653)),
            child: Slider(
              value: _sliderValue, min: 1, max: 40, divisions: 40,
              onChanged: (val) {
                setState(() {
                  _sliderValue = val;
                  _radiusInKm = _calculateRadius(val);
                });
              },
            ),
          ),
        ),
        Container(
          width: 85,
          alignment: Alignment.centerRight,
          child: Text(
            _radiusInKm >= 15000 ? "Dünya" : 
            (_radiusInKm < 1 ? "${(_radiusInKm * 1000).toInt()}m" : "${_radiusInKm.toInt()}km"),
            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2A9D8F), fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      height: 40, padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: List.generate(_categories.length, (index) {
          final bool isSelected = _selectedCategoryIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedCategoryIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent, 
                  borderRadius: BorderRadius.circular(10), 
                  boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha:0.05), blurRadius: 4)] : []
                ),
                alignment: Alignment.center,
                child: Text(_categories[index], style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFFE76F51) : Colors.grey)),
              ),
            ),
          );
        }),
      ),
    );
  }
}



