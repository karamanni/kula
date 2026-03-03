import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/listing_model.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';
import 'public_profile_screen.dart';
import 'create_listing_screen.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class ListingDetailScreen extends StatefulWidget {
  final ListingModel listing;
  const ListingDetailScreen({super.key, required this.listing});

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  late ListingModel current;
  final ScrollController _scrollController = ScrollController();
  final PageController _pageController = PageController();
  int _currentImageIndex = 0;
  bool _isScrolled = false;

  bool _isVoting = false;
  final ImagePicker _picker = ImagePicker();
  File? _evidenceFile;

  @override
  void initState() {
    super.initState();
    current = widget.listing;
    _scrollController.addListener(() {
      if (_scrollController.offset > 200 && !_isScrolled) {
        setState(() => _isScrolled = true);
      } else if (_scrollController.offset <= 200 && _isScrolled) {
        setState(() => _isScrolled = false);
      }
    });
  }

  Color _getStatusColor(ListingStatus status) {
    switch (status) {
      case ListingStatus.open:
        return const Color(0xFF2A9D8F);
      case ListingStatus.selected:
        return const Color(0xFF264653);
      case ListingStatus.completed:
        return Colors.grey.shade600;
      case ListingStatus.passive:
        return const Color(0xFFE76F51);
    }
  }

  IconData _getStatusIcon(ListingStatus status) {
    switch (status) {
      case ListingStatus.open:
        return Icons.volunteer_activism;
      case ListingStatus.selected:
        return Icons.handshake_rounded;
      case ListingStatus.completed:
        return Icons.verified_rounded;
      case ListingStatus.passive:
        return Icons.pause_circle_filled_rounded;
    }
  }

  String _getStatusDescription(ListingStatus status) {
    switch (status) {
      case ListingStatus.open:
        if (current.applicantCount > 0) {
          return "İlanına başvurular var! Aşağıdan birini seçebilirsin.";
        }
        return "İlanın yayında, yardımseverlerin başvurusu bekleniyor.";
      case ListingStatus.selected:
        return "Anlaşma sağlandı! İşlem tamamlanınca 'Tamamla' butonuna basmalısın.";
      case ListingStatus.completed:
        return "Harika! Bu yardımlaşma başarıyla tamamlandı.";
      case ListingStatus.passive:
        return "Bu ilan sahibi tarafından durduruldu.";
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _updateLocalStatus(ListingStatus newStatus) {
    if (!mounted) return;
    setState(() {
      current = ListingModel(
        id: current.id,
        ownerId: current.ownerId,
        type: current.type,
        title: current.title,
        description: current.description,
        points: current.points,
        imageUrls: current.imageUrls,
        status: newStatus,
        createdAt: current.createdAt,
        latitude: current.latitude,
        longitude: current.longitude,
        applicantCount: current.applicantCount,
        negativeVotes: current.negativeVotes,
        votersWhoReported: current.votersWhoReported,
      );
    });
  }

  Map<String, dynamic> _calculateTrustStyle() {
    int neg = current.negativeVotes;
    int pos = current.toMap()['positiveVotes'] ?? 0;
    double netScore = neg - (pos / 3);

    if (netScore >= 3) {
      return {
        'color': Colors.red.shade50,
        'label': "⚠️ GÜVENSİZ İLAN",
        'icon': Icons.gavel_rounded,
        'borderColor': Colors.red.shade200,
        'textColor': Colors.red.shade900
      };
    } else if (netScore >= 2) {
      return {
        'color': Colors.orange.shade50,
        'label': "⚠️ RİSKLİ İLAN",
        'icon': Icons.warning_amber_rounded,
        'borderColor': Colors.orange.shade200,
        'textColor': Colors.orange.shade900
      };
    } else if (netScore >= 1) {
      return {
        'color': Colors.yellow.shade50,
        'label': "⚠️ ŞÜPHELİ OLABİLİR",
        'icon': Icons.help_outline_rounded,
        'borderColor': Colors.yellow.shade300,
        'textColor': Colors.brown.shade700
      };
    } else if (pos > neg + 2) {
      return {
        'color': const Color(0xFFECFDF5),
        'label': "✅ GÜVENİLİR İLAN",
        'icon': Icons.verified_user_rounded,
        'borderColor': const Color(0xFFA7F3D0),
        'textColor': const Color(0xFF065F46)
      };
    } else {
      return {
        'color': Colors.white,
        'label': "",
        'icon': null,
        'borderColor': Colors.transparent,
        'textColor': Colors.black
      };
    }
  }

  DateTime _getExpirationDate() {
    if (current.toMap()['expirationDate'] != null) {
      return DateTime.parse(current.toMap()['expirationDate']);
    }
    return current.createdAt.add(const Duration(days: 30));
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final bool isOwner = user?.uid == current.ownerId;
    final bool isAdmin = user?.email == "karamanni@gmail.com";
    final trustStyle = _calculateTrustStyle();
    final Color themeColor = current.type == ListingType.offering
        ? const Color(0xFF2A9D8F)
        : const Color(0xFFE76F51);
    final DateTime expireDate = _getExpirationDate();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverAppBar(
                expandedHeight: 400,
                pinned: true,
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.white,
                elevation: _isScrolled ? 4 : 0,
                leading: _buildGlassBackButton(),
                actions: [
                  if ((isOwner || isAdmin) && current.status != ListingStatus.completed) ...[
                    _buildGlassActionBtn(Icons.edit, () => _showEditDialog()),
                    _buildGlassActionBtn(
                        current.status == ListingStatus.passive
                            ? Icons.visibility_off
                            : Icons.visibility,
                        () => _toggleStatus()),
                    _buildGlassActionBtn(
                        Icons.delete_outline, () => _deleteListing(),
                        color: Colors.redAccent),
                  ]
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      current.imageUrls.isNotEmpty
                          ? PageView.builder(
                              controller: _pageController,
                              onPageChanged: (index) =>
                                  setState(() => _currentImageIndex = index),
                              itemCount: current.imageUrls.length,
                              itemBuilder: (context, index) => Image.network(
                                  current.imageUrls[index],
                                  fit: BoxFit.cover),
                            )
                          : _buildPlaceholder(themeColor),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black26,
                                Colors.transparent,
                                Colors.transparent
                              ],
                              stops: [
                                0.0,
                                0.3,
                                1.0
                              ]),
                        ),
                      ),
                      if (current.imageUrls.length > 1)
                        Positioned(
                          bottom: 30,
                          right: 20,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha:0.5),
                                borderRadius: BorderRadius.circular(30)),
                            child: Text(
                              "${_currentImageIndex + 1}/${current.imageUrls.length}",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  transform: Matrix4.translationValues(0, -24, 0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Üst Bilgi Barı (Status Bar)
                        _buildTopStatusBar(),
                        const SizedBox(height: 16),

                        // Güven Rozeti
                        if (trustStyle['label'].isNotEmpty)
                          _buildTrustAlertBadge(trustStyle),

                        // --- YER DEĞİŞİKLİĞİ BURADA YAPILDI ---
                        // Chip (Etiket) artık burada
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 20),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: _getStatusColor(current.status).withValues(alpha:0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: _getStatusColor(current.status).withValues(alpha:0.3))),
                          child: Row(
                            children: [
                              Icon(_getStatusIcon(current.status),
                                  color: _getStatusColor(current.status)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(_getStatusDescription(current.status),
                                    style: TextStyle(
                                        color: _getStatusColor(current.status),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13)),
                              ),
                            ],
                          ),
                        ),
                        // -------------------------------------

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                  color: themeColor.withValues(alpha:0.1),
                                  borderRadius: BorderRadius.circular(12)),
                              child: Text(
                                current.type == ListingType.offering
                                    ? "TEKLİF VERİYOR"
                                    : "YARDIM ARIYOR",
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: themeColor,
                                    fontSize: 11,
                                    letterSpacing: 0.5),
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(Icons.stars_rounded,
                                    color: Color(0xFFFFB703), size: 24),
                                const SizedBox(width: 6),
                                Text("${current.points} KP",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 20,
                                        color: Color(0xFF264653))),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),
                        Text(current.title,
                            style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF264653),
                                height: 1.1)),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Icon(Icons.calendar_today_rounded,
                                size: 14, color: Colors.grey.shade400),
                            const SizedBox(width: 6),
                            Text("Bitiş: ${_formatDate(expireDate)}",
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),

                        const SizedBox(height: 32),
                        _ownerCard(),
                        const SizedBox(height: 32),
                        const Divider(
                            color: Color(0xFFF1F3F5), thickness: 1.5),
                        const SizedBox(height: 32),

                        const Text("Detaylar",
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF264653))),
                        const SizedBox(height: 12),
                        Text(
                          current.description,
                          style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade700,
                              height: 1.6,
                              letterSpacing: 0.2),
                        ),

                        const SizedBox(height: 40),
                        _buildTrustVotingSection(user),
                        const SizedBox(height: 40),

                        if (isOwner) ...[
                          Row(
                            children: [
                              const Text("Başvurular",
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF264653))),
                              const SizedBox(width: 8),
                              Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                      color: Color(0xFFE9C46A),
                                      shape: BoxShape.circle),
                                  child: Text("${current.applicantCount}",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: Colors.white)))
                            ],
                          ),
                          const SizedBox(height: 16),
                          _applicationsList(),
                        ],
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!isOwner)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 34),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha:0.08),
                        blurRadius: 20,
                        offset: const Offset(0, -5))
                  ],
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: _applicantActionButton(user),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- YARDIMCI WIDGETLAR ---

  Widget _buildGlassBackButton() => Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: Colors.white.withValues(alpha:0.8), shape: BoxShape.circle),
      child: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          color: Colors.black87,
          onPressed: () => Navigator.pop(context)));

  Widget _buildGlassActionBtn(IconData icon, VoidCallback onTap,
          {Color color = Colors.black87}) =>
      Container(
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha:0.8), shape: BoxShape.circle),
          child: IconButton(
              icon: Icon(icon, size: 22), color: color, onPressed: onTap));

  // Bu widget artık kullanılmıyor olabilir, yukarı taşıdık ama eski yerini boş bırakmak için silebiliriz veya boş döndürebiliriz.
  // Ancak yukarıda manuel eklediğimiz için bu fonksiyonu kaldırabiliriz ya da sadece logic için tutabiliriz.
  Widget _buildTopStatusBar() {
    // Yukarıda manuel olarak eklediğimiz için burada boş döndürüyoruz ki çift görünmesin.
    return const SizedBox(); 
  }

  Widget _buildStatusBanner(String text, IconData icon, Color color) =>
      Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: color.withValues(alpha:0.1),
              borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
                child: Text(text,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: color)))
          ]));

  Widget _ownerCard() => FutureBuilder<UserModel?>(
      future: DatabaseService().getUser(current.ownerId),
      builder: (c, s) {
        if (!s.hasData) return const SizedBox();
        return InkWell(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => PublicProfileScreen(uid: s.data!.uid))),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFFF8F9FA),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200)),
            child: Row(
              children: [
                Hero(
                    tag: "avatar_${s.data!.uid}",
                    child: CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        backgroundImage: null,
                        child: Text(s.data!.displayName?[0] ?? "?",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF264653))))),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.data!.displayName ?? "",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF264653))),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.star_rounded,
                          size: 16, color: Color(0xFFFFB703)),
                      const SizedBox(width: 4),
                      Text(s.data!.rating.toStringAsFixed(1),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.grey))
                    ]),
                  ],
                ),
                const Spacer(),
                const Icon(Icons.arrow_forward_ios_rounded,
                    size: 16, color: Colors.grey)
              ],
            ),
          ),
        );
      });

  Widget _applicantActionButton(User? u) {
    if (u == null) return const SizedBox();
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getApplications(current.id),
      builder: (c, sn) {
        if (!sn.hasData) return const SizedBox();
        final myApp = sn.data
            ?.where((a) => a['applicantId'] == u.uid)
            .firstOrNull;

        if (myApp == null && current.status == ListingStatus.open) {
          return ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF264653),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () async {
              await DatabaseService().applyToListing(current.id, u.uid);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Başvuru yapıldı!")));
            },
            child: const Text("Hemen Başvur",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          );
        }

        if (myApp != null && myApp['status'] == 'approved') {
          bool applicantDone = myApp['applicantCompleted'] ?? false;
          return Column(
            children: [
              _buildStatusBanner("ONAYLANDI!", Icons.handshake, Colors.green),
              const SizedBox(height: 16),
              applicantDone
                  ? Container(
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(20)),
                      child: const Text("Onayınız Bekleniyor...",
                          style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold)))
                  : ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2A9D8F),
                          foregroundColor: Colors.white,
                          elevation: 8,
                          shadowColor:
                              const Color(0xFF2A9D8F).withValues(alpha:0.4),
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20))),
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text("İşlemi Tamamla",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      onPressed: () async {
                        await DatabaseService()
                            .markAsCompleted(current.id, u.uid, false);
                        await Future.delayed(const Duration(milliseconds: 600));
                        if (!mounted) return;
                        final updated =
                            await DatabaseService().getListingById(current.id);
                        if (updated?.status == ListingStatus.completed) {
                          _showRatingDialog(current.ownerId);
                          _updateLocalStatus(ListingStatus.completed);
                        }
                      },
                    ),
            ],
          );
        }

        return Container(
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: const Color(0xFFE9C46A).withValues(alpha:0.2),
                borderRadius: BorderRadius.circular(20)),
            child: const Text("Başvurunuz Değerlendiriliyor",
                style: TextStyle(
                    color: Color(0xFFCA8A04), fontWeight: FontWeight.bold)));
      },
    );
  }

  Widget _buildTrustAlertBadge(Map<String, dynamic> style) {
    int pos = current.toMap()['positiveVotes'] ?? 0;
    int neg = current.negativeVotes;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
          color: style['color'],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: style['borderColor'], width: 1.5)),
      child: Row(children: [
        Icon(style['icon'], color: style['textColor'], size: 24),
        const SizedBox(width: 12),
        Text(style['label'],
            style: TextStyle(
                color: style['textColor'],
                fontWeight: FontWeight.bold,
                fontSize: 14)),
        const Spacer(),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha:0.6),
                borderRadius: BorderRadius.circular(8)),
            child: Text("👍 $pos 👎 $neg",
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.bold)))
      ]),
    );
  }

  Widget _buildTrustVotingSection(User? currentUser) {
    if (currentUser == null || currentUser.uid == current.ownerId) {
      return const SizedBox.shrink();
    }
    bool alreadyVoted =
        current.votersWhoReported.contains(currentUser.uid);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Topluluk Denetimi",
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF264653))),
          const SizedBox(height: 4),
          Text(
              alreadyVoted
                  ? "Geri bildiriminiz alındı. Teşekkürler!"
                  : "Bu ilanın güvenli olmadığını mı düşünüyorsun?",
              style:
                  TextStyle(fontSize: 13, color: Colors.grey.shade600)),
          const SizedBox(height: 16),
          if (!alreadyVoted)
            Row(children: [
              Expanded(
                  child: _voteButton(
                      label: "GÜVENİLİR",
                      icon: Icons.verified_user_rounded,
                      color: const Color(0xFF2A9D8F),
                      onTap: () =>
                          _handleTrustVote(currentUser.uid, true))),
              const SizedBox(width: 12),
              Expanded(
                  child: _voteButton(
                      label: "RAPORLA",
                      icon: Icons.report_gmailerrorred_rounded,
                      color: const Color(0xFFE76F51),
                      onTap: () => _showReportReasonDialog(currentUser.uid))),
            ]),
        ],
      ),
    );
  }

  Widget _voteButton(
      {required String label,
      required IconData icon,
      required Color color,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: _isVoting ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
              border: Border.all(color: color.withValues(alpha:0.3)),
              borderRadius: BorderRadius.circular(16),
              color: Colors.white),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 12))
          ])),
    );
  }

  void _showReportReasonDialog(String voterId) {
    final reasons = [
      "Sahte İlan",
      "Yanıltıcı Konum",
      "Yanıltıcı Puan",
      "İçerik Uygunsuz"
    ];
    _evidenceFile = null;
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (context) => StatefulBuilder(
            builder: (ctx, setModalState) => Padding(
                padding: EdgeInsets.only(
                    left: 24,
                    right: 24,
                    top: 24,
                    bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Rapor Detayları",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      GestureDetector(
                          onTap: () async {
                            final XFile? photo =
                                await _picker.pickImage(source: ImageSource.camera);
                            if (photo != null) {
                              setModalState(() => _evidenceFile = File(photo.path));
                            }
                          },
                          child: Container(
                              width: double.infinity,
                              height: 140,
                              decoration: BoxDecoration(
                                  color: const Color(0xFFF8F9FA),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: Colors.grey.shade200)),
                              child: _evidenceFile != null
                                  ? ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(20),
                                      child: Image.file(_evidenceFile!,
                                          fit: BoxFit.cover))
                                  : const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                          Icon(Icons.add_a_photo_outlined,
                                              size: 40, color: Colors.grey),
                                          SizedBox(height: 8),
                                          Text("Kanıt Fotoğrafı Çek")
                                        ]))),
                      const SizedBox(height: 20),
                      ...reasons.map((r) => ListTile(
                          title: Text(r),
                          trailing: const Icon(Icons.arrow_forward_ios,
                              size: 14),
                          onTap: () {
                            Navigator.pop(context);
                            _handleTrustVote(voterId, false,
                                reason: r, evidence: _evidenceFile);
                          }))
                    ]))));
  }

  Future<void> _handleTrustVote(String voterId, bool isPositive,
      {String? reason, File? evidence}) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isVoting = true);
    bool shouldDelete = await DatabaseService().submitTrustVote(
        listing: current,
        voterId: voterId,
        isPositive: isPositive,
        reason: reason,
        evidenceImage: evidence);
    if (!mounted) return;
    setState(() => _isVoting = false);
    if (shouldDelete) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(
          content: Text("İlan kaldırıldı."),
          backgroundColor: Color(0xFFE76F51)));
    } else {
      _refreshListing();
      messenger.showSnackBar(SnackBar(
          content: Text(
              isPositive ? "Geri bildirim alındı!" : "Rapor iletildi.")));
    }
  }

  Widget _applicationsList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getApplications(current.id),
      builder: (c, sn) {
        if (!sn.hasData) return const Center(child: CircularProgressIndicator());
        final apps = sn.data!;
        if (apps.isEmpty) {
          return const Text("Henüz başvuru yok.",
              style: TextStyle(color: Colors.grey));
        }
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: apps.length,
          separatorBuilder: (c, i) => const SizedBox(height: 12),
          itemBuilder: (cc, i) => _appCard(apps[i]),
        );
      },
    );
  }

  Widget _appCard(Map<String, dynamic> app) {
    final aid = app['applicantId'];
    return FutureBuilder<UserModel?>(
      future: DatabaseService().getUser(aid),
      builder: (c, s) => Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha:0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ]),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
              backgroundColor: const Color(0xFF264653).withValues(alpha:0.1),
              child: Text(s.data?.displayName?[0] ?? "?",
                  style: const TextStyle(
                      color: Color(0xFF264653),
                      fontWeight: FontWeight.bold))),
          title: Text(s.data?.displayName ?? "Yükleniyor...",
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(
              app['status'] == 'pending'
                  ? 'Onay Bekliyor'
                  : 'Anlaşma Sağlandı',
              style: TextStyle(
                  fontSize: 12,
                  color: app['status'] == 'approved'
                      ? Colors.green
                      : Colors.orange)),
          trailing: _ownerActionButtons(app, aid),
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => PublicProfileScreen(uid: aid))),
        ),
      ),
    );
  }

  Widget _ownerActionButtons(Map<String, dynamic> app, String aid) {
    final String status = app['status'];
    bool ownerDone = app['ownerCompleted'] ?? false;
    bool applicantDone = app['applicantCompleted'] ?? false;

    if (status == 'pending') {
      if (current.status == ListingStatus.selected) return const SizedBox();
      return ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE76F51),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          onPressed: () async {
            await DatabaseService().approveApplication(current.id, aid);
            _updateLocalStatus(ListingStatus.selected);
          },
          child: const Text("SEÇ",
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)));
    }
    if (status == 'approved') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            applicantDone ? "Hazır ✅" : "Bekleniyor ⏳",
            style: TextStyle(
                fontSize: 10,
                color: applicantDone ? Colors.green : Colors.orange,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          if (!ownerDone)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                    onTap: () => _showInternalCancelDialog(aid),
                    child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Text("İptal",
                            style: TextStyle(
                                color: Colors.red,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline)))),
                const SizedBox(width: 8),
                ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2A9D8F),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(0, 30),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    onPressed: () async {
                      await DatabaseService()
                          .markAsCompleted(current.id, aid, true);
                      await Future.delayed(const Duration(milliseconds: 600));
                      if (!mounted) return;
                      final updated =
                          await DatabaseService().getListingById(current.id);
                      if (updated?.status == ListingStatus.completed) {
                        _showRatingDialog(aid);
                        _updateLocalStatus(ListingStatus.completed);
                      }
                    },
                    child: const Text("BİTİR",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold))),
              ],
            )
          else
            const Text("Onayladın 👍",
                style: TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      );
    }
    return const SizedBox();
  }

  void _showInternalCancelDialog(String aid) {
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text("Anlaşmayı İptal Et"),
                content: const Text(
                    "Seçilen kişiyle anlaşmayı bozmak üzeresin. İlan tekrar 'Yayında' durumuna geçecek. Onaylıyor musun?"),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("Vazgeç")),
                  TextButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await DatabaseService()
                            .cancelAgreement(current.id, aid);
                        if (mounted) {
                          _updateLocalStatus(ListingStatus.open);
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      "Anlaşma iptal edildi, ilan tekrar yayında.")));
                        }
                      },
                      child: const Text("EVET, İPTAL ET",
                          style: TextStyle(color: Colors.red)))
                ]));
  }

  void _showRatingDialog(String targetUserId) {
    double selectedRating = 5.0;
    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (c, setS) => AlertDialog(
                    title: const Text("Değerlendir"),
                    content: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                            5,
                            (i) => IconButton(
                                icon: Icon(
                                    i < selectedRating
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: Colors.amber),
                                onPressed: () =>
                                    setS(() => selectedRating = i + 1.0)))),
                    actions: [
                      ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await DatabaseService()
                                .submitRating(targetUserId, selectedRating);
                          },
                          child: const Text("GÖNDER"))
                    ])));
  }

  Widget _buildPlaceholder(Color themeColor) => Container(
      color: themeColor.withValues(alpha:0.1),
      child: Center(
          child: Icon(
              current.type == ListingType.offering
                  ? Icons.volunteer_activism
                  : Icons.handshake,
              size: 80,
              color: themeColor.withValues(alpha:0.5))));

  void _deleteListing() async {
    await DatabaseService().deleteListing(current.id);
    if (mounted) Navigator.pop(context);
  }

  void _toggleStatus() async {
    final next = current.status == ListingStatus.passive
        ? ListingStatus.open
        : ListingStatus.passive;
    final upd = ListingModel(
        id: current.id,
        ownerId: current.ownerId,
        type: current.type,
        title: current.title,
        description: current.description,
        points: current.points,
        imageUrls: current.imageUrls,
        status: next,
        createdAt: current.createdAt,
        latitude: current.latitude,
        longitude: current.longitude,
        applicantCount: current.applicantCount,
        negativeVotes: current.negativeVotes,
        votersWhoReported: current.votersWhoReported);
    await DatabaseService().updateListing(upd);
    if (mounted) setState(() => current = upd);
  }

  void _showEditDialog() {
    Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) =>
                    CreateListingScreen(existingListing: current)))
        .then((_) => _refreshListing());
  }

  void _refreshListing() async {
    final updated = await DatabaseService().getListingById(current.id);
    if (updated != null && mounted) setState(() => current = updated);
  }

  String _formatDate(DateTime date) =>
      "${date.day}.${date.month}.${date.year}";
}