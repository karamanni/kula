import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/listing_model.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';
import 'public_profile_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  final ListingModel listing;
  const ListingDetailScreen({super.key, required this.listing});

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  late ListingModel current;
  final ScrollController _scrollController = ScrollController();
  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    current = widget.listing;
    _scrollController.addListener(() {
      if (_scrollController.offset > 150 && !_isScrolled) {
        setState(() => _isScrolled = true);
      } else if (_scrollController.offset <= 150 && _isScrolled) {
        setState(() => _isScrolled = false);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final bool isOwner = user?.uid == current.ownerId;
    final bool isComp = current.status == ListingStatus.completed;
    final Color themeColor = current.type == ListingType.offering 
        ? const Color(0xFF2A9D8F) // Teal
        : const Color(0xFFE9C46A); // Hardal

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // 1. GÖRSEL KAPAK VE BAŞLIK
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: _isScrolled ? 2 : 0,
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: _isScrolled ? 0 : 0.5),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back),
                color: _isScrolled ? Colors.black : Colors.black87,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            actions: [
              if (isOwner && !isComp) ...[
                _circleActionBtn(Icons.edit, () => _showEditDialog()),
                _circleActionBtn(
                  current.status == ListingStatus.passive ? Icons.visibility_off : Icons.visibility, 
                  () => _toggleStatus()
                ),
                _circleActionBtn(Icons.delete_outline, () => _deleteListing(), color: Colors.red),
              ]
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: current.imageUrls.isNotEmpty
                  ? Image.network(
                      current.imageUrls.first,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: themeColor.withValues(alpha: 0.1),
                      child: Center(
                        child: Icon(
                          current.type == ListingType.offering ? Icons.volunteer_activism : Icons.handshake,
                          size: 80,
                          color: themeColor.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
            ),
          ),

          // 2. İÇERİK
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Kategori ve Puan Rozetleri
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: themeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          current.type == ListingType.offering ? "TEKLİF VERİYOR" : "YARDIM ARIYOR",
                          style: TextStyle(fontWeight: FontWeight.bold, color: themeColor, fontSize: 12),
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.stars, color: Colors.orange, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        "${current.points} KP",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.orange),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Başlık
                  Text(
                    current.title,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF264653)),
                  ),

                  // Durum Bannerları
                  if (isComp) _buildStatusBanner("Tamamlandı", Icons.check_circle, Colors.grey)
                  else if (current.status == ListingStatus.selected) _buildStatusBanner("İşlem Sürüyor", Icons.hourglass_top, Colors.blue)
                  else if (current.status == ListingStatus.passive) _buildStatusBanner("Yayında Değil", Icons.pause_circle, Colors.red),

                  const SizedBox(height: 24),

                  // İlan Sahibi Kartı
                  _ownerCard(),

                  const SizedBox(height: 24),
                  const Divider(height: 1),
                  const SizedBox(height: 24),

                  // Açıklama
                  const Text(
                    "Açıklama",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    current.description,
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade700, height: 1.6),
                  ),

                  const SizedBox(height: 40),

                  // BAŞVURU ALANI (Logic)
                  if (isOwner) ...[
                    const Text("Başvurular", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
                    const SizedBox(height: 10),
                    _applicationsList(user?.uid),
                  ] else if (current.status == ListingStatus.selected && !isOwner) ...[
                     // Eğer seçilen kişi bu kullanıcıysa durumu göster
                    _selectedApplicantUI(user),
                  ],
                  
                  // Alt boşluk (Fab/Button için)
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      
      // 3. SABİT ALT BUTON (Sadece uygun durumlarda)
      bottomSheet: !isOwner && !isComp && current.status == ListingStatus.open
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))],
              ),
              child: _applicantActionButton(user),
            )
          : null,
    );
  }

  // --- YARDIMCI WIDGETLAR ---

  Widget _circleActionBtn(IconData icon, VoidCallback onTap, {Color color = Colors.black87}) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: _isScrolled ? 0 : 0.5),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon),
        color: _isScrolled ? color : Colors.black87,
        onPressed: onTap,
      ),
    );
  }

  Widget _buildStatusBanner(String text, IconData icon, Color color) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Text(text, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _ownerCard() {
    return FutureBuilder<UserModel?>(
      future: DatabaseService().getUser(current.ownerId),
      builder: (c, s) {
        if (!s.hasData) return const SizedBox(); // Yükleniyor...
        return InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(uid: s.data!.uid))),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.grey.shade200,
                child: Text(
                  s.data!.displayName![0].toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF264653)),
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.data!.displayName ?? "Kullanıcı",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF264653)),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.star, size: 14, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        s.data!.rating.toStringAsFixed(1),
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                      const SizedBox(width: 8),
                      Text("• İlan Sahibi", style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            ],
          ),
        );
      },
    );
  }

  // --- BAŞVURU MANTIĞI (LOGIC UI) ---

  Widget _applicantActionButton(User? u) {
    if (u == null) return const SizedBox();
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getApplications(current.id),
      builder: (c, sn) {
        final myApp = sn.data?.where((a) => a['applicantId'] == u.uid).firstOrNull;
        
        // Henüz başvurmamış
        if (myApp == null) {
          return ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2A9D8F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            onPressed: () async {
              await DatabaseService().applyToListing(current.id, u.uid);
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Başvuru gönderildi!")));
            },
            child: const Text("BAŞVURU YAP", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          );
        }

        // Başvurmuş, Durumunu Göster
        String statusText = "Beklemede";
        Color statusColor = Colors.orange;
        if (myApp['status'] == 'approved') { statusText = "Onaylandı! İletişime Geç"; statusColor = Colors.green; }
        
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, color: statusColor),
              const SizedBox(width: 10),
              Text(statusText, style: TextStyle(fontWeight: FontWeight.bold, color: statusColor)),
            ],
          ),
        );
      },
    );
  }

  Widget _applicationsList(String? myUid) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getApplications(current.id),
      builder: (c, sn) {
        if (!sn.hasData) return const Center(child: CircularProgressIndicator());
        final apps = sn.data!;
        if (apps.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
            child: const Center(child: Text("Henüz başvuru yok.", style: TextStyle(color: Colors.grey))),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: apps.length,
          itemBuilder: (cc, i) => _appCard(apps[i], true),
        );
      },
    );
  }

  Widget _appCard(Map<String, dynamic> app, bool isOwner) {
    final aid = app['applicantId'];
    return FutureBuilder<UserModel?>(
      future: DatabaseService().getUser(aid),
      builder: (c, s) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(backgroundColor: Colors.grey.shade200, child: const Icon(Icons.person, color: Colors.grey)),
          title: Text(s.data?.displayName ?? "...", style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(_translateStatus(app['status'])),
          trailing: _actionButtons(app, isOwner, aid),
          onTap: s.data != null ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(uid: aid))) : null,
        ),
      ),
    );
  }

  Widget _selectedApplicantUI(User? u) {
     if (u == null) return const SizedBox();
     return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getApplications(current.id),
      builder: (c, sn) {
        final myApp = sn.data?.where((a) => a['applicantId'] == u.uid).firstOrNull;
        if (myApp == null) return const SizedBox();
        
        // Eğer seçilmiş kişiysem, aksiyon butonlarını göster (Tamamlandı butonu vb.)
        return Column(
          children: [
            const Text("Bu görevi üstlendin!", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
            const SizedBox(height: 10),
            _actionButtons(myApp, false, u.uid),
          ],
        );
      }
    );
  }

  // --- BUTON MANTIĞI (Aynı Logic, Yeni UI) ---
  Widget _actionButtons(Map<String, dynamic> app, bool isOwner, String aid) {
    if (app['status'] == 'pending') {
      if (current.status != ListingStatus.open) return const Text("Kapalı", style: TextStyle(color: Colors.grey));
      return isOwner 
        ? ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2A9D8F), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20)),
            onPressed: () => DatabaseService().approveApplication(current.id, aid), 
            child: const Text("ONAYLA")
          )
        : const Chip(label: Text("Beklemede"), backgroundColor: Colors.orangeAccent);
    }
    
    if (app['status'] == 'approved') {
       // Tamamla Butonları
       bool done = isOwner ? (app['ownerCompleted'] ?? false) : (app['applicantCompleted'] ?? false);
       if (done) return const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.check, color: Colors.green), SizedBox(width: 4), Text("Sen Tamamladın")]);
       
       return ElevatedButton.icon(
         icon: const Icon(Icons.check_circle_outline, size: 18),
         label: const Text("Tamamla"),
         style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
         onPressed: () => DatabaseService().markAsCompleted(current.id, aid, isOwner),
       );
    }
    
    if (app['status'] == 'completed' && current.status == ListingStatus.completed) {
       if (isOwner) {
         return TextButton.icon(
           icon: const Icon(Icons.star, color: Colors.amber),
           label: const Text("Puan Ver"),
           onPressed: () => _showRatingDialog(aid),
         );
       }
       return const Icon(Icons.done_all, color: Colors.green);
    }
    
    return const SizedBox();
  }

  String _translateStatus(String s) {
    switch (s) {
      case 'pending': return 'Onay Bekliyor';
      case 'approved': return 'Onaylandı (Devam Ediyor)';
      case 'completed': return 'Tamamlandı';
      default: return s;
    }
  }

  // --- DİALOGLAR (Aynı Logic) ---
  void _showEditDialog() {
    final tC = TextEditingController(text: current.title);
    final dC = TextEditingController(text: current.description);
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text("İlanı Düzenle"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: tC, decoration: const InputDecoration(labelText: "Başlık")),
          const SizedBox(height: 10),
          TextField(controller: dC, decoration: const InputDecoration(labelText: "Açıklama"), maxLines: 3),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text("İptal")),
          ElevatedButton(onPressed: () async {
            // Model güncelleme logic'i aynen korundu
            final upd = ListingModel(
              id: current.id, ownerId: current.ownerId, type: current.type,
              title: tC.text, description: dC.text, points: current.points,
              imageUrls: current.imageUrls, // Resimleri koru
              status: current.status, createdAt: current.createdAt,
              latitude: current.latitude, longitude: current.longitude
            );
            await DatabaseService().updateListing(upd);
            setState(() => current = upd);
            if (c.mounted) Navigator.pop(c);
          }, child: const Text("Kaydet"))
        ],
      )
    );
  }

  void _deleteListing() async {
    await DatabaseService().deleteListing(current.id);
    if (mounted) Navigator.pop(context);
  }

  void _toggleStatus() async {
    final next = current.status == ListingStatus.passive ? ListingStatus.open : ListingStatus.passive;
    // ... Güncelleme mantığı ...
     final upd = ListingModel(
      id: current.id, ownerId: current.ownerId, type: current.type,
      title: current.title, description: current.description, points: current.points,
      imageUrls: current.imageUrls,
      status: next, createdAt: current.createdAt,
       latitude: current.latitude, longitude: current.longitude
    );
    await DatabaseService().updateListing(upd);
    setState(() => current = upd);
  }

  void _showRatingDialog(String target) {
    double stars = 5.0;
    showDialog(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text("Kullanıcıyı Değerlendir"),
              content: StatefulBuilder(
                  builder: (cc, ss) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                            5,
                            (i) => IconButton(
                                  icon: Icon(i < stars ? Icons.star : Icons.star_border, color: Colors.amber, size: 30),
                                  onPressed: () => ss(() => stars = i + 1.0),
                                )),
                      )),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c), child: const Text("Vazgeç")),
                ElevatedButton(
                    onPressed: () async {
                      await DatabaseService().submitRating(target, stars);
                      if (c.mounted) { Navigator.pop(c); }
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Puanınız iletildi!")));
                      }
                    },
                    child: const Text("GÖNDER"))
              ],
            ));
  }
}

extension ListExt<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}