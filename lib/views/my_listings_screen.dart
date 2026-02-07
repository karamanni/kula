import 'package:flutter/material.dart';
import '../models/listing_model.dart';
import '../services/database_service.dart';
import 'listing_detail_screen.dart';

class MyListingsScreen extends StatefulWidget {
  final String uid;
  const MyListingsScreen({super.key, required this.uid});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> with SingleTickerProviderStateMixin {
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
        title: const Text("Verdiğim İlanlar"),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: "AKTİF"),
            Tab(text: "ONAYLANDI"),
            Tab(text: "PASİF"),
            Tab(text: "TAMAMLANDI"),
          ],
        ),
      ),
      body: StreamBuilder<List<ListingModel>>(
        stream: DatabaseService().getMyListings(widget.uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final items = snapshot.data!;
          
          return TabBarView(
            controller: _tabController,
            children: [
              _buildList(items.where((l) => l.status == ListingStatus.open).toList()),
              _buildList(items.where((l) => l.status == ListingStatus.selected).toList()),
              _buildList(items.where((l) => l.status == ListingStatus.passive).toList()),
              _buildList(items.where((l) => l.status == ListingStatus.completed).toList()),
            ],
          );
        },
      ),
    );
  }

  Widget _buildList(List<ListingModel> items) {
    if (items.isEmpty) return const Center(child: Text("Bu kategoride ilan yok."));
    return ListView.builder(
      itemCount: items.length,
      padding: const EdgeInsets.all(10),
      itemBuilder: (context, i) {
        final item = items[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text("${item.points} KP", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _getStatusChip(item.status),
              ],
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: item))),
          ),
        );
      },
    );
  }

  Widget _getStatusChip(ListingStatus status) {
    String label;
    Color color;

    switch (status) {
      case ListingStatus.open: label = "AKTİF"; color = Colors.green; break;
      case ListingStatus.selected: label = "ONAYLANDI"; color = Colors.blue; break;
      case ListingStatus.completed: label = "TAMAMLANMIŞ"; color = Colors.grey; break;
      case ListingStatus.passive: label = "PASİF"; color = Colors.orange; break;
    }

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