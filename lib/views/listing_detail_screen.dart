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

  @override
  void initState() {
    super.initState();
    current = widget.listing;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final bool isOwner = user?.uid == current.ownerId;
    final bool isComp = current.status == ListingStatus.completed;

    return Scaffold(
      appBar: AppBar(
        title: Text(current.title),
        actions: [
          if (isOwner && !isComp) ...[
            IconButton(icon: const Icon(Icons.edit), onPressed: () => _showEditDialog()),
            IconButton(icon: const Icon(Icons.delete), onPressed: () => _deleteListing()),
            IconButton(
              icon: Icon(current.status == ListingStatus.passive ? Icons.play_arrow : Icons.pause),
              onPressed: () => _toggleStatus(),
            ),
          ]
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _infoCard(),
          const SizedBox(height: 20),
          _ownerTile(),
          const Divider(),
          const Text("Açıklama", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          Text(current.description, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 20),
          Text("Ödül: ${current.points} KP", 
              style: const TextStyle(fontSize: 20, color: Colors.green, fontWeight: FontWeight.bold)),
          
          if (isComp) 
            _buildCompletedBanner()
          else if (current.status == ListingStatus.selected)
            _buildSelectedBanner(),

          const SizedBox(height: 30),
          if (isOwner) ...[
            const Text("BAŞVURULAR", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
            _applicationsList(user?.uid),
          ] else if (!isComp && current.status != ListingStatus.selected) ...[
            _applicantUI(user),
          ] else if (!isOwner && current.status == ListingStatus.selected) ...[
            _selectedApplicantUI(user),
          ]
        ]),
      ),
    );
  }

  Widget _buildCompletedBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey[400]!),
      ),
      child: const Center(
        child: Column(
          children: [
            Icon(Icons.archive, color: Colors.grey, size: 40),
            SizedBox(height: 10),
            Text("BU İŞLEM TAMAMLANMIŞ VE ARŞİVLENMİŞTİR", 
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            Text("Artık üzerinde işlem yapılamaz.", style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: const Center(
        child: Column(
          children: [
            Icon(Icons.check_circle, color: Colors.blue, size: 40),
            SizedBox(height: 10),
            Text("YARDIMSEVER SEÇİLDİ", 
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
            Text("İşlem şu an devam ediyor.", style: TextStyle(fontSize: 12, color: Colors.blue)),
          ],
        ),
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (current.type == ListingType.offering ? Colors.green : Colors.orange).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(15)
      ),
      child: Row(children: [
        Icon(current.type == ListingType.offering ? Icons.volunteer_activism : Icons.handshake, 
             color: current.type == ListingType.offering ? Colors.green : Colors.orange, size: 40),
        const SizedBox(width: 15),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(current.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text(current.type == ListingType.offering ? "Teklif" : "İstek"),
        ])),
      ]),
    );
  }

  Widget _ownerTile() {
    return FutureBuilder<UserModel?>(
      future: DatabaseService().getUser(current.ownerId),
      builder: (c, s) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(s.data?.displayName ?? "Yükleniyor...", style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text("İlan Sahibi"),
        trailing: s.data != null ? Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.star, color: Colors.amber, size: 16), Text(s.data!.rating.toStringAsFixed(1))]) : null,
        onTap: s.data != null ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(uid: s.data!.uid))) : null,
      )
    );
  }

  Widget _applicationsList(String? myUid) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getApplications(current.id),
      builder: (c, sn) {
        if (!sn.hasData) return const CircularProgressIndicator();
        final apps = sn.data!;
        if (apps.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Text("Henüz başvuru yok."));
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: apps.length,
          itemBuilder: (cc, i) => _appCard(apps[i], true),
        );
      }
    );
  }

  Widget _appCard(Map<String, dynamic> app, bool isOwner) {
    final aid = app['applicantId'];
    return FutureBuilder<UserModel?>(
      future: DatabaseService().getUser(aid),
      builder: (c, s) => Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(s.data?.displayName ?? "..."),
          subtitle: Text("Durum: ${_translateStatus(app['status'])}"),
          trailing: _actionButtons(app, isOwner, aid),
          onTap: s.data != null ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(uid: aid))) : null,
        )
      )
    );
  }

  String _translateStatus(String s) {
    switch (s) {
      case 'pending': return 'Beklemede';
      case 'approved': return 'Onaylandı';
      case 'completed': return 'Tamamlandı';
      default: return s;
    }
  }

  Widget _actionButtons(Map<String, dynamic> app, bool isOwner, String aid) {
    if (app['status'] == 'pending') {
      if (current.status == ListingStatus.selected || current.status == ListingStatus.completed) {
        return const Text("Kapatıldı", style: TextStyle(color: Colors.grey));
      }
      return isOwner 
        ? ElevatedButton(onPressed: () => DatabaseService().approveApplication(current.id, aid), child: const Text("ONAYLA"))
        : const Text("Beklemede");
    }
    if (app['status'] == 'approved' || (app['status'] == 'completed' && current.status == ListingStatus.completed)) {
      if (current.status == ListingStatus.completed) {
         return IconButton(
          icon: const Icon(Icons.star, color: Colors.amber),
          onPressed: () => _showRatingDialog(isOwner ? aid : current.ownerId),
        );
      }
      
      bool done = isOwner ? (app['ownerCompleted'] ?? false) : (app['applicantCompleted'] ?? false);
      return done 
        ? const Icon(Icons.hourglass_bottom, color: Colors.orange)
        : ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
            onPressed: () => DatabaseService().markAsCompleted(current.id, aid, isOwner),
            child: const Text("BİTTİ")
          );
    }
    return const Icon(Icons.check_circle, color: Colors.green);
  }

  Widget _applicantUI(User? u) {
    if (u == null) return const SizedBox();
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getApplications(current.id),
      builder: (c, sn) {
        final myApp = sn.data?.where((a) => a['applicantId'] == u.uid).firstOrNull;
        if (myApp == null) {
          if (current.status != ListingStatus.open) return const SizedBox();
          return SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              onPressed: () async {
                await DatabaseService().applyToListing(current.id, u.uid);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Başvuru yapıldı!")));
                }
              },
              child: const Text("BAŞVURU YAP"),
            ),
          );
        }
        return _appCard(myApp, false);
      }
    );
  }

  Widget _selectedApplicantUI(User? u) {
     if (u == null) return const SizedBox();
     return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getApplications(current.id),
      builder: (c, sn) {
        final myApp = sn.data?.where((a) => a['applicantId'] == u.uid).firstOrNull;
        if (myApp == null) {
           return const Center(child: Text("Bu ilan için başka bir kullanıcı seçildi."));
        }
        return _appCard(myApp, false);
      }
    );
  }

  void _showEditDialog() {
    final tC = TextEditingController(text: current.title);
    final dC = TextEditingController(text: current.description);
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text("İlanı Düzenle"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: tC, decoration: const InputDecoration(labelText: "Başlık")),
          TextField(controller: dC, decoration: const InputDecoration(labelText: "Açıklama"), maxLines: 3),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text("İptal")),
          ElevatedButton(onPressed: () async {
            final upd = ListingModel(
              id: current.id, ownerId: current.ownerId, type: current.type,
              title: tC.text, description: dC.text, points: current.points,
              status: current.status, createdAt: current.createdAt
            );
            await DatabaseService().updateListing(upd);
            setState(() => current = upd);
            if (c.mounted) { Navigator.pop(c); }
          }, child: const Text("Kaydet"))
        ],
      )
    );
  }

  void _deleteListing() async {
    await DatabaseService().deleteListing(current.id);
    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _toggleStatus() async {
    final next = current.status == ListingStatus.passive ? ListingStatus.open : ListingStatus.passive;
    final upd = ListingModel(
      id: current.id, ownerId: current.ownerId, type: current.type,
      title: current.title, description: current.description, points: current.points,
      status: next, createdAt: current.createdAt
    );
    await DatabaseService().updateListing(upd);
    setState(() => current = upd);
  }

  void _showRatingDialog(String target) {
    double stars = 5.0;
    showDialog(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text("Değerlendir"),
              content: StatefulBuilder(
                  builder: (cc, ss) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                            5,
                            (i) => IconButton(
                                  icon: Icon(i < stars ? Icons.star : Icons.star_border, color: Colors.amber),
                                  onPressed: () => ss(() => stars = i + 1.0),
                                )),
                      )),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c), child: const Text("İptal")),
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