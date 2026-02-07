import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/listing_provider.dart';
import '../models/listing_model.dart';
import 'listing_detail_screen.dart';
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final listings = context.watch<ListingProvider>().listings;
    return Scaffold(
      appBar: AppBar(title: const Text("Yakındaki Yardımlar")),
      body: GoogleMap(
        initialCameraPosition: const CameraPosition(target: LatLng(41.0082, 28.9784), zoom: 12),
        markers: listings.where((l) => l.status == ListingStatus.open).map((l) => Marker(
  markerId: MarkerId(l.id),
  position: LatLng(l.latitude, l.longitude), // Dinamik konuma bağlandı
  infoWindow: InfoWindow(
    title: l.title,
    snippet: "${l.points} KP",
    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
  ),
  icon: BitmapDescriptor.defaultMarkerWithHue(
    l.type == ListingType.offering ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueOrange
  ),
)).toSet(),
      ),
    );
  }
}
