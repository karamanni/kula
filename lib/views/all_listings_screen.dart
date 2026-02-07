import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/listing_provider.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';

class AllListingsScreen extends StatefulWidget {
  const AllListingsScreen({super.key});
  @override
  State<AllListingsScreen> createState() => _AllListingsScreenState();
}

class _AllListingsScreenState extends State<AllListingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;
  String _q = "";

  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); }

  @override
  Widget build(BuildContext context) {
    final listings = context.watch<ListingProvider>().listings;
    
    // Arama filtresi
    final filtered = listings.where((l) => l.title.toLowerCase().contains(_q.toLowerCase()) && l.status == ListingStatus.open).toList();
    
    // DÜZELTME: .requesting yerine .request kullanıyoruz
    final offers = filtered.where((l) => l.type == ListingType.offering).toList();
    final requests = filtered.where((l) => l.type == ListingType.request).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("İlanlarda Ara"),
        bottom: TabBar(
          controller: _tab,
          tabs: const [Tab(text: "TEKLİFLER"), Tab(text: "İSTEKLER")],
        )
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: "Ara...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)
              )
            )
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [_list(offers), _list(requests)]
            )
          )
        ]
      )
    );
  }

  Widget _list(List<ListingModel> items) => items.isEmpty 
    ? const Center(child: Text("Bulunamadı")) 
    : ListView.builder(
        itemCount: items.length,
        itemBuilder: (c, i) => ListTile(
          title: Text(items[i].title),
          subtitle: Text(items[i].description, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Text("${items[i].points} KP", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: items[i]))),
        )
      );
}