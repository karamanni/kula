import 'package:flutter/material.dart';
import '../models/listing_model.dart';
import '../services/database_service.dart';
import 'package:uuid/uuid.dart';

class ListingProvider with ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  List<ListingModel> _listings = [];

  List<ListingModel> get listings => _listings;

  ListingProvider() {
    _initListings();
  }

  void _initListings() {
    _dbService.getListings().listen((data) {
      _listings = data;
      notifyListeners();
    }, onError: (error) {
      debugPrint("ListingProvider: AKIŞ HATASI: $error");
    });
  }

  Future<void> addListing({
    required String ownerId,
    required String title,
    required String desc,
    required int points,
    required ListingType type,
    List<String> images = const [], // Resim desteği eklendi
  }) async {
    // 1. İlanı yeni alanlarla birlikte oluşturuyoruz
    final listing = ListingModel(
      id: const Uuid().v4(), 
      ownerId: ownerId, 
      title: title, 
      description: desc,
      points: points, 
      imageUrls: images,
      type: type, 
      status: ListingStatus.open, // 🟢 YENİ: İlan artık 'open' olarak başlar
      createdAt: DateTime.now(),
      ownerConfirmed: false,      // 🟢 YENİ: Onay mekanizması eklendi
      applicantConfirmed: false,   // 🟢 YENİ
    );

    try {
      // 2. 🟢 KRİTİK DEĞİŞİKLİK: 'createListing' yerine Escrow metodunu çağırıyoruz
      // Bu metod artık otomatik olarak 1 KP bedel alacak ve gerekirse puanı bloke edecek.
      await _dbService.createListingWithEscrow(listing);
      
      // Yerel listeyi güncelle
      _listings.insert(0, listing);
      notifyListeners();
    } catch (e) {
      // Burada hata gelirse (örneğin: "Yetersiz Puan") UI bunu yakalayabilir
      debugPrint("ListingProvider: HATA (İlan Ekleme): $e");
      rethrow; 
    }
  }
}
