import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/listing_model.dart';
import '../models/user_model.dart';

class DatabaseService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<void> saveUser(UserModel u) async {
    if (Firebase.apps.isEmpty) return;
    try {
      await _db.collection('users').doc(u.uid).set(u.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint("DatabaseService: HATA (saveUser): $e");
      rethrow;
    }
  }

  Future<void> createUser(UserModel u) async => await saveUser(u);

  Future<UserModel?> getUser(String uid) async {
    if (Firebase.apps.isEmpty) return null;
    var d = await _db.collection('users').doc(uid).get();
    return (d.exists && d.data() != null) ? UserModel.fromMap(d.data()!) : null;
  }

  Future<void> updatePoints(String uid, int p) async { if (Firebase.apps.isEmpty) return; await _db.collection('users').doc(uid).update({'totalPoints': p}); }

  Future<void> rewardReferrer(String rId, int amt) async {
    if (Firebase.apps.isEmpty) return;
    try {
      await _db.collection('users').doc(rId).update({'totalPoints': FieldValue.increment(amt)});
    } catch (e) {
      final sn = await _db.collection('users').where('referralCode', isEqualTo: rId).get();
      if (sn.docs.isNotEmpty) { await sn.docs.first.reference.update({'totalPoints': FieldValue.increment(amt)}); }
    }
  }

  Stream<List<ListingModel>> getListings() {
    if (Firebase.apps.isEmpty) return Stream.value(<ListingModel>[]);
    
    return _db
        .collection('listings')
        .orderBy('createdAt', descending: true) // <-- BU SATIRI EKLE (Yeniden eskiye)
        .snapshots()
        .map((snapshot) {
      List<ListingModel> items = [];
      for (var doc in snapshot.docs) {
        try {
          final listing = ListingModel.fromMap(doc.data());
          if (listing.status == ListingStatus.open) { items.add(listing); }
        } catch (e) { debugPrint("DatabaseService: İlan ayrıştırılamadı (${doc.id}): $e"); }
      }
      return items;
    });
  }

  Future<void> createListing(ListingModel l) async { if (Firebase.apps.isEmpty) return; await _db.collection('listings').doc(l.id).set(l.toMap()); }
  Future<void> updateListing(ListingModel l) async { if (Firebase.apps.isEmpty) return; await _db.collection('listings').doc(l.id).update(l.toMap()); }
  Future<void> deleteListing(String id) async { if (Firebase.apps.isEmpty) return; await _db.collection('listings').doc(id).delete(); }

  Future<void> applyToListing(String lid, String uid) async {
    if (Firebase.apps.isEmpty) return;
    await _db.collection('listings').doc(lid).collection('applications').doc(uid).set({
      'id': uid, 'applicantId': uid, 'listingId': lid, 'status': 'pending', 
      'timestamp': FieldValue.serverTimestamp(), 'ownerCompleted': false, 'applicantCompleted': false
    });
    await _db.collection('users').doc(uid).collection('my_applications').doc(lid).set({
      'id': uid, 'listingId': lid, 'status': 'pending', 'timestamp': FieldValue.serverTimestamp()
    });
  }

  Future<void> withdrawApplication(String lid, [String? uid]) async {
    if (Firebase.apps.isEmpty) return;
    String uId = uid ?? FirebaseAuth.instance.currentUser?.uid ?? "";
    if (uId.isEmpty) return;
    await _db.collection('listings').doc(lid).collection('applications').doc(uId).delete();
    await _db.collection('users').doc(uId).collection('my_applications').doc(lid).delete();
  }

  Stream<List<Map<String, dynamic>>> getApplications(String lid) {
    if (Firebase.apps.isEmpty) return Stream.value(<Map<String, dynamic>>[]);
    return _db.collection('listings').doc(lid).collection('applications').snapshots().map((s) => s.docs.map((d) => d.data()).toList());
  }

  Future<void> approveApplication(String lid, String uid) async {
    if (Firebase.apps.isEmpty) return;
    await _db.collection('listings').doc(lid).collection('applications').doc(uid).update({'status': 'approved'});
    await _db.collection('users').doc(uid).collection('my_applications').doc(lid).update({'status': 'approved'});
    await _db.collection('listings').doc(lid).update({'status': 'selected'});
  }

  Future<void> markAsCompleted(String lid, String aid, bool isOwner) async {
    if (Firebase.apps.isEmpty) return;
    final field = isOwner ? 'ownerCompleted' : 'applicantCompleted';
    final appRef = _db.collection('listings').doc(lid).collection('applications').doc(aid);
    await appRef.update({field: true});
    final sn = await appRef.get();
    if (sn.data()?['ownerCompleted'] == true && sn.data()?['applicantCompleted'] == true) {
      await _db.runTransaction((tx) async {
        final lDoc = await tx.get(_db.collection('listings').doc(lid));
        if (!lDoc.exists) return;
        final l = ListingModel.fromMap(lDoc.data()!);
        String p = (l.type == ListingType.offering) ? l.ownerId : aid;
        String r = (l.type == ListingType.offering) ? aid : l.ownerId;
        int comm = (l.points * 0.1).round();
        tx.update(_db.collection('users').doc(r), {'totalPoints': FieldValue.increment(-l.points)});
        tx.update(_db.collection('users').doc(p), {'totalPoints': FieldValue.increment(l.points - comm)});
        tx.set(_db.collection('users').doc('admin_account'), {'totalPoints': FieldValue.increment(comm)}, SetOptions(merge: true));
        tx.update(_db.collection('listings').doc(lid), {'status': 'completed'});
        tx.update(appRef, {'status': 'completed'});
      });
    }
  }

  Future<void> submitRating(String uId, double s) async {
    if (Firebase.apps.isEmpty) return;
    final ref = _db.collection('users').doc(uId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) {
        double cur = (snap.data()?['rating'] ?? 0.0).toDouble();
        int count = (snap.data()?['totalRatings'] ?? 0);
        tx.update(ref, {'rating': ((cur * count) + s) / (count + 1), 'totalRatings': count + 1});
      }
    });
  }

  Stream<List<ListingModel>> getMyListings(String uid) {
    if (Firebase.apps.isEmpty) return Stream.value(<ListingModel>[]);
    return _db.collection('listings').where('ownerId', isEqualTo: uid).snapshots().map((s) => s.docs.map((d) => ListingModel.fromMap(d.data())).toList());
  }
  // --- BURADAN AŞAĞISINI YAPIŞTIR ---

  // Kullanıcının kendi başvurularını çeker (ActivityScreen ile uyumlu)
  Stream<QuerySnapshot> getMyApplications(String uid) {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    
    return _db
        .collection('users')
        .doc(uid)
        .collection('my_applications')
        //.orderBy('timestamp', descending: true) // En son başvuru en üstte
        .snapshots();
  }

  // ID'ye göre ilanı çeker (ActivityScreen'de detay göstermek için)
  Future<ListingModel?> getListingById(String id) async {
    if (Firebase.apps.isEmpty) return null;
    try {
      var d = await _db.collection('listings').doc(id).get();
      return (d.exists && d.data() != null) ? ListingModel.fromMap(d.data()!) : null;
    } catch (e) {
      debugPrint("İlan detayı çekilemedi: $e");
      return null;
    }
  }

  // --- BURAYA KADAR ---
} // <-- Sınıf burada bitiyor
