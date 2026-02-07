import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("İyilik Kahramanları"),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Kullanıcıları puanlarına göre azalan sırada getiriyoruz
        stream: FirebaseFirestore.instance
            .collection('users')
            .orderBy('totalPoints', descending: true)
            .limit(20) 
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Bir hata oluştu"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final users = snapshot.data!.docs
              .map((doc) => UserModel.fromMap(doc.data() as Map<String, dynamic>))
              .toList();

          if (users.isEmpty) return const Center(child: Text("Henüz kahraman yok."));

          return Column(
            children: [
              _buildTopThree(users.take(3).toList()), // İlk 3 için podyum tasarımı
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: users.length > 3 ? users.length - 3 : 0,
                  itemBuilder: (context, index) {
                    final user = users[index + 3];
                    return _buildLeaderboardTile(user, index + 4);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- İLK 3 KAHRAMAN (PODYUM) ---
  Widget _buildTopThree(List<UserModel> topUsers) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF2A9D8F).withValues(alpha: 0.05),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (topUsers.length > 1) _buildPodiumItem(topUsers[1], 2, 70), // 2. Numara
          if (topUsers.isNotEmpty) _buildPodiumItem(topUsers[0], 1, 90), // ŞAMPİYON
          if (topUsers.length > 2) _buildPodiumItem(topUsers[2], 3, 60), // 3. Numara
        ],
      ),
    );
  }

  Widget _buildPodiumItem(UserModel user, int rank, double size) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.topRight,
          children: [
            CircleAvatar(
              radius: size / 2,
              backgroundColor: Colors.white,
              child: CircleAvatar(
                radius: (size / 2) - 4,
                backgroundColor: Colors.grey[200],
                backgroundImage: const NetworkImage("https://via.placeholder.com/150"),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: rank == 1 ? const Color(0xFFE9C46A) : Colors.grey,
                shape: BoxShape.circle,
              ),
              child: Text(
                "$rank", 
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          user.displayName ?? "İsimsiz", 
          style: const TextStyle(fontWeight: FontWeight.bold)
        ),
        Text(
          "${user.totalPoints} KP", 
          style: const TextStyle(color: Color(0xFF2A9D8F), fontSize: 12, fontWeight: FontWeight.bold)
        ),
      ],
    );
  }

  // --- LİSTE SATIRI ---
  Widget _buildLeaderboardTile(UserModel user, int rank) {
    return ListTile(
      leading: SizedBox(
        width: 40,
        child: Text(
          "#$rank", 
          style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)
        ),
      ),
      title: Text(user.displayName ?? "İsimsiz"),
      subtitle: Text("${user.totalRatings} değerlendirme"),
      trailing: Text(
        "${user.totalPoints} KP",
        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2A9D8F)),
      ),
    );
  }
}