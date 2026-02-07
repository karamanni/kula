import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';

class MyApplicationsScreen extends StatefulWidget {
  final String uid;
  const MyApplicationsScreen({super.key, required this.uid});

  @override
  State<MyApplicationsScreen> createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends State<MyApplicationsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Başvurularım"),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: "AKTİF"),
            Tab(text: "ONAY BEKLEYEN"),
            Tab(text: "PASİF"),
            Tab(text: "TAMAMLANDI"),
          ],
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: DatabaseService().getMyApplications(widget.uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final apps = snapshot.data!;

          return TabBarView(
            controller: _tabController,
            children: [
              _buildAppList(apps, 'approved'),
              _buildAppList(apps, 'pending'),
              _buildAppList(apps, 'passive'),
              _buildAppList(apps, 'completed'),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAppList(List<Map<String, dynamic>> apps, String filter) {
    return ListView.builder(
      itemCount: apps.length,
      padding: const EdgeInsets.all(10),
      itemBuilder: (cc, i) {
        final app = apps[i];
        return FutureBuilder<ListingModel?>(
          future: DatabaseService().getListingById(app['listingId']),
          builder: (ccc, ls) {
            final l = ls.data;
            if (l == null) return const SizedBox();
            
            bool shouldShow = false;
            if (filter == 'passive') {
              shouldShow = l.status == ListingStatus.passive;
            } else if (filter == 'completed') {
              shouldShow = app['status'] == 'completed';
            } else {
              shouldShow = app['status'] == filter && l.status != ListingStatus.passive && l.status != ListingStatus.completed;
            }

            if (!shouldShow) return const SizedBox();

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                title: Text(l.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text("Değer: ${l.points} KP", style: const TextStyle(color: Colors.green, fontSize: 12)),
                    const SizedBox(height: 8),
                    _getApplicationStatusChip(app, l),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
              ),
            );
          }
        );
      },
    );
  }

  Widget _getApplicationStatusChip(Map<String, dynamic> app, ListingModel listing) {
    String label;
    Color color;
    final String appStatus = app['status'];

    if (appStatus == 'completed') { label = "TAMAMLANMIŞ"; color = Colors.grey; }
    else if (appStatus == 'approved') { label = "SEÇİLDİNİZ"; color = Colors.green; }
    else if (listing.status == ListingStatus.selected || listing.status == ListingStatus.completed) { label = "ÜZGÜNÜM"; color = Colors.red; }
    else if (appStatus == 'pending') { label = "ONAY BEKLİYOR"; color = Colors.orange; }
    else { label = "BEKLEMEDE"; color = Colors.blue; }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}