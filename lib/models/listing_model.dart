import 'package:cloud_firestore/cloud_firestore.dart';

enum ListingType { 
  seeking,  // Yardım Arıyorum
  offering  // Destek Veriyorum
}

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
  final String? acceptedApplicantId; 
  final bool ownerConfirmed;        
  final bool applicantConfirmed;    
  final int applicantCount;   
  final int positiveVotes;      

  // 🛡️ GÜVEN SİSTEMİ İÇİN EKLENEN ALANLAR
  final int negativeVotes;           // İlana verilen "Dürüst Değil" oyu sayısı
  final List<String> votersWhoReported; // Manipülasyonu önlemek için oy verenlerin UID listesi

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
    this.positiveVotes = 0,
    this.status = ListingStatus.open,
    required this.createdAt,
    this.acceptedApplicantId,
    this.ownerConfirmed = false,
    this.applicantConfirmed = false,
    this.applicantCount = 0,
    // Varsayılan başlangıç değerleri
    this.negativeVotes = 0,
    this.votersWhoReported = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerId': ownerId,
      'type': type.name,
      'title': title,
      'description': description,
      'points': points,
      'imageUrls': imageUrls,
      'latitude': latitude,
      'longitude': longitude,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'acceptedApplicantId': acceptedApplicantId,
      'ownerConfirmed': ownerConfirmed,
      'applicantConfirmed': applicantConfirmed,
      'applicantCount': applicantCount,
      // 🛡️ Yeni alanlar Map'e eklendi
      'negativeVotes': negativeVotes,
      'votersWhoReported': votersWhoReported,
    };
  }

  factory ListingModel.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic date) {
      if (date is Timestamp) return date.toDate();
      if (date is String) return DateTime.tryParse(date) ?? DateTime.now();
      return DateTime.now();
    }

    ListingType parseType(String? val) {
      if (val == 'requesting' || val == 'request' || val == 'seeking') return ListingType.seeking;
      return ListingType.offering; 
    }

    ListingStatus parseStatus(String? val) {
      return ListingStatus.values.firstWhere(
        (e) => e.name == val, 
        orElse: () => ListingStatus.open
      );
    }

    return ListingModel(
      id: map['id']?.toString() ?? '',
      ownerId: map['ownerId']?.toString() ?? '',
      type: parseType(map['type']?.toString()),
      title: map['title']?.toString() ?? 'Başlıksız İlan',
      description: map['description']?.toString() ?? '',
      points: (map['points'] is int) ? map['points'] : int.tryParse(map['points']?.toString() ?? '0') ?? 0,
      imageUrls: (map['imageUrls'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      status: parseStatus(map['status']?.toString()),
      createdAt: parseDate(map['createdAt']),
      acceptedApplicantId: map['acceptedApplicantId'],
      ownerConfirmed: map['ownerConfirmed'] ?? false,
      applicantConfirmed: map['applicantConfirmed'] ?? false,
      applicantCount: (map['applicantCount'] as int?) ?? 0,
      // 🛡️ Yeni alanlar Factory'e eklendi
      negativeVotes: (map['negativeVotes'] as int?) ?? 0,
      votersWhoReported: List<String>.from(map['votersWhoReported'] ?? []),
    );
  }
}