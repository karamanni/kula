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
  }) async {
    final listing = ListingModel(
      id: const Uuid().v4(), ownerId: ownerId, title: title, description: desc,
      points: points, type: type, createdAt: DateTime.now(),
    );
    try {
      await _dbService.createListing(listing);
    } catch (e) {
      debugPrint("ListingProvider: HATA (İlan Ekleme): $e");
      rethrow;
    }
  }
}