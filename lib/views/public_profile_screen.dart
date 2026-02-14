import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/user_model.dart';
import '../models/listing_model.dart';

class PublicProfileScreen extends StatefulWidget {
  final String uid;
  const PublicProfileScreen({super.key, required this.uid});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  final DatabaseService _db = DatabaseService();
  double? _distanceInKm;
  bool _loadingDistance = true;

  @override
  void initState() {
    super.initState();
    _calculateDistance();
  }

  Future<void> _calculateDistance() async {
    try {
      UserModel? targetUser = await _db.getUser(widget.uid);
      if (targetUser?.location == null) {
        if (mounted) setState(() => _loadingDistance = false);
        return;
      }

      Position myPos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      double dist = Geolocator.distanceBetween(
        myPos.latitude, 
        myPos.longitude, 
        targetUser!.location!.latitude, 
        targetUser.location!.longitude
      );

      if (mounted) {
        setState(() {
          _distanceInKm = dist / 1000;
          _loadingDistance = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingDistance = false);
      debugPrint("Mesafe hatası: $e");
    }
  }

  // --- 🛡️ GÜVEN SKORU GETİRME ---
  Stream<QuerySnapshot> _getTrustRatingsStream() {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .collection('trust_ratings')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final isMe = currentUid == widget.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: const BackButton(color: Colors.black),
        ),
      ),
      // Profil içeriği appbar'ın altına kaysın diye extendBodyBehindAppBar kullanabiliriz ama
      // burada sadelik için normal akışta bırakıyoruz.
      body: FutureBuilder<UserModel?>(
        future: _db.getUser(widget.uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final user = snapshot.data!;
          
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 40),
            child: Column(
              children: [
                // 1. PROFİL BAŞLIĞI
                _buildProfileHeader(user),
                
                // 🛡️ SOSYAL GÜVEN SKORU KARTI
                _buildTrustScoreCard(isMe),

                // 🛡️ GÜVEN TAZELEME GÖREVİ (Varsa)
                if (user.penaltyCount > 0) _buildTrustRecoveryWidget(user),

                const SizedBox(height: 20),
                
                // 2. İSTATİSTİKLER ŞERİDİ
                _buildStatsRow(user),

                const SizedBox(height: 24),

                // 3. MESAFE BİLGİSİ
                _buildDistanceSection(),

                const SizedBox(height: 24),

                // 4. İYİLİK DÖNGÜSÜ
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Row(
                    children: [
                      const Text("İyilik Döngüsü", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
                      const Spacer(),
                      Icon(Icons.history_edu, color: Colors.grey.shade400),
                    ],
                  ),
                ),
                _buildHorizontalInteractionList(user.uid),

                const SizedBox(height: 30),

                // 5. DEĞERLENDİRMELER
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white, 
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.03), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    children: [
                      const Text("Platform Puanı", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Spacer(),
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 24),
                      const SizedBox(width: 5),
                      Text(user.rating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    ],
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  // --- 🌟 GÜVEN SKORU WIDGET ---
  Widget _buildTrustScoreCard(bool isMe) {
    return StreamBuilder<QuerySnapshot>(
      stream: _getTrustRatingsStream(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final docs = snapshot.data!.docs;
        
        double totalScore = 0;
        Map<String, int> relationshipCounts = {
          'Okul Arkadaşım': 0, 'İş Arkadaşım': 0, 'Mahalleden': 0,
          'Çocukluk Arkadaşım': 0, 'Sosyal Medya': 0, 'Akrabam': 0,
          'Tanımıyorum': 0, 'Gerçek Kişi Değil': 0,
        };

        for (var doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          totalScore += (data['score'] ?? 0);
          String rel = data['relationship'] ?? '';
          if (relationshipCounts.containsKey(rel)) {
            relationshipCounts[rel] = relationshipCounts[rel]! + 1;
          }
        }

        double averageScore = docs.isEmpty ? 0 : totalScore / docs.length;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              // 🟢 DÜZELTME: .withOpacity kullanıldı
              colors: [const Color(0xFF2A9D8F).withValues(alpha:0.15), Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF2A9D8F).withValues(alpha:0.3)),
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // PUAN DAİRESİ
                  Column(
                    children: [
                      Container(
                        width: 70, height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: const Color(0xFF2A9D8F), width: 3),
                        ),
                        child: Center(
                          child: Text(
                            averageScore.toStringAsFixed(1),
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF264653)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text("${docs.length} Kişi Kefil", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
                    ],
                  ),
                  const SizedBox(width: 16),
                  
                  // DAĞILIM TABLOSU
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Sosyal Güven Ağı", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF264653))),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6, runSpacing: 6,
                          children: relationshipCounts.entries.where((e) => e.value > 0).map((e) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.withValues(alpha:0.2)),
                              ),
                              child: Text("${e.key} (${e.value})", style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                            );
                          }).toList(),
                        ),
                        if (docs.isEmpty) const Text("Henüz kimse referans olmamış.", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
              
              if (!isMe) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF264653),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => _showRatingBottomSheet(context),
                    icon: const Icon(Icons.how_to_reg, size: 20),
                    label: const Text("Bu Kişiyi Tanıyorum", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ]
            ],
          ),
        );
      },
    );
  }

  // --- 🗳️ OYLAMA BOTTOM SHEET ---
  void _showRatingBottomSheet(BuildContext ctx) {
    String selectedRel = 'Okul Arkadaşım';
    double score = 8.0;
    final List<String> options = ['Okul Arkadaşım', 'İş Arkadaşım', 'Mahalleden', 'Çocukluk Arkadaşım', 'Sosyal Medya', 'Akrabam', 'Tanımıyorum', 'Gerçek Kişi Değil'];

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(left: 24, right: 24, top: 24, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Referans Ol", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF264653))),
                  const SizedBox(height: 8),
                  const Text("Bu kişiyi nereden tanıyorsunuz ve güven dereceniz nedir?", style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 20),
                  
                  // 🟢 DÜZELTME: SEÇENEKLERİN OKUNABİLİRLİĞİ ARTIRILDI
                  Wrap(
                    spacing: 10, runSpacing: 10,
                    children: options.map((option) {
                      bool isSelected = selectedRel == option;
                      return ChoiceChip(
                        label: Text(option),
                        selected: isSelected,
                        // Seçili değilken beyaz, seçiliyken koyu yeşil
                        selectedColor: const Color(0xFF2A9D8F),
                        backgroundColor: Colors.white,
                        side: isSelected ? BorderSide.none : BorderSide(color: Colors.grey.shade300),
                        // Yazı rengi: Seçiliyken BEYAZ, değilken SİYAH
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87, 
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
                        ),
                        onSelected: (val) => setModalState(() => selectedRel = option),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Güven Puanı:", style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(score.toInt().toString(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFFE9C46A))),
                    ],
                  ),
                  Slider(
                    value: score, min: 1, max: 10, divisions: 9,
                    activeColor: const Color(0xFFE9C46A),
                    onChanged: (val) => setModalState(() => score = val),
                  ),
                  
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2A9D8F), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      onPressed: () async {
                        final myUid = FirebaseAuth.instance.currentUser?.uid;
                        if (myUid != null) {
                          // Service üzerinden işlem
                          await _db.submitReference(
                            targetUid: widget.uid,
                            raterUid: myUid,
                            relationship: selectedRel,
                            score: score
                          );
                          
                          if (!context.mounted) return;
                          Navigator.pop(context);
                          
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text("Referansınız eklendi!")));
                        }
                      },
                      child: const Text("ONAYLA VE GÖNDER", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTrustRecoveryWidget(UserModel user) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha:0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.blue.withValues(alpha:0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.blue, size: 20),
              const SizedBox(width: 8),
              const Text("Güven Tazeleme Süreci", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
              const Spacer(),
              _buildPenaltyBadge(user.penaltyCount),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Topluluk güvenini yeniden kazanmak için bir komşuna destek vermelisin.",
            style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
          ),
          const SizedBox(height: 15),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: 0.3, 
              backgroundColor: Colors.blue.withValues(alpha:0.1),
              color: Colors.blue,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          const Center(child: Text("1/3 Destek Tamamlandı", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue))),
        ],
      ),
    );
  }

  Widget _buildPenaltyBadge(int count) {
    String label = count == 1 ? "⚠️ GÜVENSİZ" : (count == 2 ? "🚫 RİSKLİ" : "💀 ENGELLİ");
    Color color = count == 1 ? Colors.orange : (count == 2 ? Colors.red : Colors.black);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha:0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildProfileHeader(UserModel user) {
    return Column(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundColor: const Color(0xFFE9F5F5),
          child: Text(
            user.displayName?[0].toUpperCase() ?? "K",
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF2A9D8F)),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          user.displayName ?? "Kullanıcı",
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF264653)),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.purple.withValues(alpha:0.1), borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                const Icon(Icons.auto_awesome, size: 16, color: Colors.purple),
                const SizedBox(width: 4),
                Text("${user.kulaScore} Karma", style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold)),
              ]),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.orange.withValues(alpha:0.1), borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                const Icon(Icons.stars, size: 16, color: Colors.orange),
                const SizedBox(width: 4),
                Text("${user.totalPoints} KP", style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
              ]),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildStatsRow(UserModel user) {
    final int totalTransactions = user.successfulHelps + user.successfulSupports;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.03), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _statItem(user.successfulHelps.toString(), "Yardım Etti", const Color(0xFF2A9D8F)),
          Container(width: 1, height: 40, color: Colors.grey.shade200),
          _statItem(user.successfulSupports.toString(), "Destek Aldı", const Color(0xFFE9C46A)),
          Container(width: 1, height: 40, color: Colors.grey.shade200),
          _statItem(totalTransactions.toString(), "İşlem", Colors.blueGrey),
        ],
      ),
    );
  }

  Widget _statItem(String val, String label, Color color) {
    return Column(
      children: [
        Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _buildDistanceSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.03), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Konum Bilgisi", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF264653))),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _distanceItem(Icons.near_me, "Uzaklık", 
                _loadingDistance ? "..." : (_distanceInKm != null ? "${_distanceInKm!.toStringAsFixed(1)} km" : "Bilinmiyor")
              ),
              _distanceItem(Icons.map, "Bölge", "Türkiye"), 
              _distanceItem(Icons.public, "Sıralama", "#--"), 
            ],
          ),
        ],
      ),
    );
  }

  Widget _distanceItem(IconData icon, String label, String val) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF2A9D8F).withValues(alpha:0.7)),
        const SizedBox(height: 8),
        Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildHorizontalInteractionList(String uid) {
    return SizedBox(
      height: 190, 
      child: StreamBuilder<List<ListingModel>>(
        stream: DatabaseService().getCompletedInteractions(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.volunteer_activism, size: 40, color: Colors.grey.shade300),
                  const SizedBox(height: 10),
                  const Text("Henüz tamamlanmış bir etkileşim yok.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal, 
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 15),
            itemBuilder: (context, index) => _buildInteractionCard(items[index], uid),
          );
        },
      ),
    );
  }

  Widget _buildInteractionCard(ListingModel item, String profileUid) {
    final String partnerId = (item.ownerId == profileUid) ? (item.acceptedApplicantId ?? "") : item.ownerId;
    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha:0.1), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: Colors.amber.withValues(alpha:0.2), borderRadius: BorderRadius.circular(6)),
                child: Text("+${item.points} KP", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber)),
              ),
              Icon(item.type == ListingType.offering ? Icons.volunteer_activism : Icons.handshake, size: 16, color: const Color(0xFF2A9D8F))
            ],
          ),
          const SizedBox(height: 10),
          Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF264653))),
          const Spacer(),
          const Divider(height: 15),
          FutureBuilder<UserModel?>(
            future: DatabaseService().getUser(partnerId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Text("...", style: TextStyle(fontSize: 10, color: Colors.grey));
              return Row(
                children: [
                  CircleAvatar(radius: 12, backgroundColor: Colors.grey.shade200, child: Text(snapshot.data?.displayName?[0] ?? "-", style: const TextStyle(fontSize: 10))),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Etkileşim:", style: TextStyle(fontSize: 9, color: Colors.grey)),
                        Text(snapshot.data?.displayName ?? "Anonim", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}