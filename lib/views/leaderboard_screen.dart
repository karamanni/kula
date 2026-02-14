import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'public_profile_screen.dart';

class LeaderboardScreen extends StatelessWidget {
  // 🟢 initialIndex eklendi: Varsayılan olarak 0 (ilk sekme) başlar.
  final int initialIndex;
  const LeaderboardScreen({super.key, this.initialIndex = 0});

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF2A9D8F);
    final Color secondaryColor = const Color(0xFFE9C46A);
    final Color karmaColor = Colors.purple;

    return DefaultTabController(
      initialIndex: initialIndex, // 🟢 Buraya bağladık
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        appBar: AppBar(
          title: const Text("İyilik Kahramanları", style: TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
          bottom: TabBar(
            indicatorColor: primaryColor,
            labelColor: primaryColor,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(text: "Kula Bilgeleri", icon: Icon(Icons.auto_awesome)),
              Tab(text: "Destekçiler", icon: Icon(Icons.volunteer_activism)),
              Tab(text: "Zenginler", icon: Icon(Icons.stars)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildLeaderboardList(context, 'kulaScore', karmaColor, "BİLGE", "KP (Karma)"),
            _buildLeaderboardList(context, 'successfulSupports', primaryColor, "ELÇİ", "Destek"),
            _buildLeaderboardList(context, 'totalPoints', secondaryColor, "HAZNEDAR", "Puan"),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboardList(BuildContext context, String queryField, Color accentColor, String badgeLabel, String unit) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .orderBy(queryField, descending: true)
          .limit(20)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Bir hata oluştu"));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final users = snapshot.data!.docs
            .map((doc) => UserModel.fromMap(doc.data() as Map<String, dynamic>))
            .where((u) => u.email != 'karamanni@gmail.com') // Yönetici filtresi
            .take(20)
            .toList();

        if (users.isEmpty) return const Center(child: Text("Henüz kahraman yok."));

        return Column(
          children: [
            _buildTopThree(context, users.take(3).toList(), accentColor, badgeLabel, unit, queryField),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: users.length > 3 ? users.length - 3 : 0,
                itemBuilder: (context, index) {
                  final user = users[index + 3];
                  return _buildLeaderboardTile(context, user, index + 4, accentColor, unit, queryField);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopThree(BuildContext context, List<UserModel> topUsers, Color color, String badge, String unit, String field) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (topUsers.length > 1) _buildPodiumItem(context, topUsers[1], 2, 70, color, unit, field),
          if (topUsers.isNotEmpty) _buildPodiumItem(context, topUsers[0], 1, 95, color, unit, field, isChamp: true),
          if (topUsers.length > 2) _buildPodiumItem(context, topUsers[2], 3, 65, color, unit, field),
        ],
      ),
    );
  }

  Widget _buildPodiumItem(BuildContext context, UserModel user, int rank, double size, Color color, String unit, String field, {bool isChamp = false}) {
    final value = _getDynamicValue(user, field);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => PublicProfileScreen(uid: user.uid)),
        );
      },
      child: Column(
        children: [
          if (isChamp) const Icon(Icons.workspace_premium, color: Color(0xFFE9C46A), size: 30),
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CircleAvatar(
                  radius: size / 2,
                  backgroundColor: color,
                  child: CircleAvatar(
                    radius: (size / 2) - 3,
                    backgroundColor: Colors.white,
                    child: Text(
                      user.displayName?.substring(0, 1).toUpperCase() ?? "K",
                      style: TextStyle(fontSize: size / 3, fontWeight: FontWeight.bold, color: color),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                child: Text("#$rank", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(user.displayName ?? "İsimsiz", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Text("$value $unit", style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildLeaderboardTile(BuildContext context, UserModel user, int rank, Color color, String unit, String field) {
    final value = _getDynamicValue(user, field);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10)],
      ),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => PublicProfileScreen(uid: user.uid)),
          );
        },
        leading: Text("#$rank", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        title: Text(user.displayName ?? "İsimsiz", style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("${user.successfulSupports} Destek | ${user.successfulHelps} Yardım", style: const TextStyle(fontSize: 11)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
          child: Text("$value $unit", style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        ),
      ),
    );
  }

  dynamic _getDynamicValue(UserModel user, String field) {
    if (field == 'kulaScore') return user.kulaScore;
    if (field == 'successfulSupports') return user.successfulSupports;
    return user.totalPoints;
  }
}