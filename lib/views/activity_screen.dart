import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? "";

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("İyilik Takibi"),
          bottom: const TabBar(
            tabs: [
              Tab(text: "İlanlarım", icon: Icon(Icons.list_alt)),
              Tab(text: "Başvurularım", icon: Icon(Icons.front_hand_outlined)),
            ],
            indicatorColor: Color(0xFF2A9D8F),
            labelColor: Color(0xFF2A9D8F),
          ),
        ),
        body: TabBarView(
          children: [
            _MyListingsTab(uid: uid),
            _MyApplicationsTab(uid: uid),
          ],
        ),
      ),
    );
  }
}

// --- 1. SEKME: KULLANICININ KENDİ AÇTIĞI İLANLAR ---
class _MyListingsTab extends StatelessWidget {
  final String uid;
  const _MyListingsTab({required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ListingModel>>(
      stream: DatabaseService().getMyListings(uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final listings = snapshot.data!;

        if (listings.isEmpty) return _buildEmptyState("Henüz bir ilan açmadınız.");

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: listings.length,
          itemBuilder: (context, index) => _ActivityCard(
            item: listings[index],
            subtitle: "Durum: ${listings[index].status.name.toUpperCase()}",
          ),
        );
      },
    );
  }
}

// --- 2. SEKME: KULLANICININ BAŞVURU YAPTIĞI İLANLAR ---
class _MyApplicationsTab extends StatelessWidget {
  final String uid;
  const _MyApplicationsTab({required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: DatabaseService().getMyApplications(uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final apps = snapshot.data!;

        if (apps.isEmpty) return _buildEmptyState("Henüz bir başvuru yapmadınız.");

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: apps.length,
          itemBuilder: (context, index) {
            final appId = apps[index]['listingId'];
            return FutureBuilder<ListingModel?>(
              future: DatabaseService().getListingById(appId),
              builder: (context, listSnap) {
                if (!listSnap.hasData) return const SizedBox();
                return _ActivityCard(
                  item: listSnap.data!,
                  subtitle: "Başvuru Durumu: ${apps[index]['status'].toString().toUpperCase()}",
                );
              },
            );
          },
        );
      },
    );
  }
}

// --- ORTAK KART TASARIMI ---
class _ActivityCard extends StatelessWidget {
  final ListingModel item;
  final String subtitle;

  const _ActivityCard({required this.item, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(color: Color(0xFF2A9D8F))),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: item)),
        ),
      ),
    );
  }
}

Widget _buildEmptyState(String message) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.inbox, size: 64, color: Colors.grey),
        const SizedBox(height: 16),
        Text(message, style: const TextStyle(color: Colors.grey)),
      ],
    ),
  );
}