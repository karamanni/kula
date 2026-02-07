import 'package:cloud_firestore/cloud_firestore.dart';

// DİKKAT: Diğer sayfalarla uyum için 'request' ismini kullanıyoruz.
enum ListingType { offering, request }
enum ListingStatus { open, passive, selected, completed }

class ListingModel {
  final String id;
  final String ownerId;
  final ListingType type;
  final String title;
  final String description;
  final int points;
  final List<String> imageUrls;
  final double latitude;
  final double longitude;
  final ListingStatus status;
  final DateTime createdAt;

  ListingModel({
    required this.id,
    required this.ownerId,
    required this.type,
    required this.title,
    required this.description,
    required this.points,
    this.imageUrls = const [],
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.status = ListingStatus.open,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerId': ownerId,
      'type': type.name, // 'offering' veya 'request' olarak kaydeder
      'title': title,
      'description': description,
      'points': points,
      'imageUrls': imageUrls,
      'latitude': latitude,
      'longitude': longitude,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ListingModel.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic date) {
      if (date is Timestamp) return date.toDate();
      if (date is String) return DateTime.tryParse(date) ?? DateTime.now();
      return DateTime.now();
    }

    // 2. Tür Dönüşümü (Eski 'requesting' verisi gelirse 'request' yap)
    ListingType parseType(String? val) {
      if (val == 'requesting') return ListingType.request; // Eski veriyi kurtarır
      return ListingType.values.firstWhere(
        (e) => e.name == val, 
        orElse: () => ListingType.offering
      );
    }

    // 3. Statü Dönüşümü
    ListingStatus parseStatus(String? val) {
      return ListingStatus.values.firstWhere(
        (e) => e.name == val, 
        orElse: () => ListingStatus.open
      );
    }

    return ListingModel(
      id: map['id']?.toString() ?? '',
      ownerId: map['ownerId']?.toString() ?? '',
      type: parseType(map['type']),
      title: map['title']?.toString() ?? 'Başlıksız',
      description: map['description']?.toString() ?? '',
      points: (map['points'] is int) ? map['points'] : int.tryParse(map['points']?.toString() ?? '0') ?? 0,
      imageUrls: map['imageUrls'] != null ? List<String>.from(map['imageUrls']) : [],
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      status: parseStatus(map['status']),
      createdAt: parseDate(map['createdAt']),
    );
  }
}