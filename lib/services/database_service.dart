import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/listing_model.dart';
import '../models/user_model.dart';
import '../models/notification_model.dart'; 
import 'dart:io'; 
import 'package:firebase_storage/firebase_storage.dart'; 
import 'package:geolocator/geolocator.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart'; 
import 'package:path_provider/path_provider.dart'; 
import 'package:path/path.dart' as p;

class DatabaseService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  final String adminId = 'z7fjThHWqecMJUwAkfgUEY8NrPK2';

  // --- 🛠️ YARDIMCI: PROFESYONEL RESİM SIKIŞTIRMA MOTORU ---
  Future<File> _compressFile(File file, {int quality = 70, int minWidth = 1024}) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final String targetPath = p.join(tempDir.path, "temp_${DateTime.now().millisecondsSinceEpoch}.jpg");

      var result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: quality,
        minWidth: minWidth,
        minHeight: minWidth,
      );

      if (result == null) return file;
      return File(result.path);
    } catch (e) {
      debugPrint("Sıkıştırma hatası: $e");
      return file;
    }
  }

  // --- 1. MEDYA VE KONUM İŞLEMLERİ ---

  Future<List<String>> uploadImages(List<File> images, String listingId) async {
    List<String> urls = [];
    try {
      for (var i = 0; i < images.length; i++) {
        File compressedImage = await _compressFile(images[i], quality: 70, minWidth: 1080);
        final ref = FirebaseStorage.instance
            .ref()
            .child('listings')
            .child(listingId)
            .child('image_${DateTime.now().millisecondsSinceEpoch}_$i.jpg');
        await ref.putFile(compressedImage);
        String url = await ref.getDownloadURL();
        urls.add(url);
      }
    } catch (e) { debugPrint("Resim yükleme hatası: $e"); }
    return urls;
  }

  Future<void> updateUserLocation(String uid) async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
      );
      await _db.collection('users').doc(uid).update({
        'location': GeoPoint(position.latitude, position.longitude),
      });
    } catch (e) { debugPrint("Konum hatası: $e"); }
  }

  Future<String?> uploadBannerImage(File image) async {
    try {
      File compressed = await _compressFile(image, quality: 75, minWidth: 1280);
      String fileName = "banner_${DateTime.now().millisecondsSinceEpoch}.jpg";
      final ref = FirebaseStorage.instance.ref().child('banners').child(fileName);
      await ref.putFile(compressed);
      return await ref.getDownloadURL();
    } catch (e) { return null; }
  }

  // --- 2. KULLANICI VE REFERANS İŞLEMLERİ ---

  String generateReferralCode(String email) => email.toLowerCase().trim();

  Future<bool> checkReferralCodeExists(String emailCode) async {
    if (emailCode.isEmpty) return false;
    final sn = await _db.collection('users')
        .where('referralCode', isEqualTo: emailCode.toLowerCase().trim())
        .get();
    return sn.docs.isNotEmpty;
  }

  Future<void> saveUser(UserModel u) async {
    try { await _db.collection('users').doc(u.uid).set(u.toMap(), SetOptions(merge: true)); }
    catch (e) { debugPrint("saveUser HATA: $e"); }
  }

  Future<void> createUser(UserModel u) async => await saveUser(u);

  Future<UserModel?> getUser(String uid) async {
    var d = await _db.collection('users').doc(uid).get();
    return (d.exists && d.data() != null) ? UserModel.fromMap(d.data()!) : null;
  }

  Future<void> updatePoints(String uid, int p) async { 
    await _db.collection('users').doc(uid).update({'totalPoints': p}); 
  }

  Future<void> submitRating(String targetUserId, double rating) async {
    final userRef = _db.collection('users').doc(targetUserId);
    try {
      await _db.runTransaction((tx) async {
        DocumentSnapshot snap = await tx.get(userRef);
        if (!snap.exists) return;
        double currentRating = (snap.get('rating') ?? 0.0).toDouble();
        int currentCount = snap.get('ratingCount') ?? 0;
        int newCount = currentCount + 1;
        double newRating = ((currentRating * currentCount) + rating) / newCount;
        tx.update(userRef, {'rating': newRating, 'ratingCount': newCount});
      });
      sendNotification(
        targetUserId: targetUserId,
        title: "Yeni Değerlendirme! ⭐",
        body: "Bir kullanıcı profiline $rating yıldız verdi.",
        type: "system",
        relatedId: targetUserId
      );
    } catch (e) { debugPrint("Puanlama hatası: $e"); }
  }

  Future<void> submitReference({
    required String targetUid,
    required String raterUid,
    required String relationship,
    required double score
  }) async {
    try {
      await _db.collection('users').doc(targetUid).collection('trust_ratings').doc(raterUid).set({
        'score': score,
        'relationship': relationship,
        'timestamp': FieldValue.serverTimestamp(),
        'raterId': raterUid,
      });
      final raterDoc = await _db.collection('users').doc(raterUid).get();
      final raterName = raterDoc.data()?['displayName'] ?? "Bir kullanıcı";
      await sendNotification(
        targetUserId: targetUid,
        title: "Güven Puanın Arttı! 🛡️",
        body: "$relationship $raterName sana kefil oldu ($score Puan).",
        type: "trust",
        relatedId: raterUid
      );
    } catch (e) {
      debugPrint("Referans hatası: $e");
    }
  }

  Future<void> rewardReferrer(String emailCode, int amt) async {
    try {
      final sn = await _db.collection('users')
          .where('referralCode', isEqualTo: emailCode.toLowerCase().trim())
          .get();
      if (sn.docs.isNotEmpty) {
        await sn.docs.first.reference.update({'totalPoints': FieldValue.increment(amt)});
      }
    } catch (e) { debugPrint("Ödül hatası: $e"); }
  }

  Future<void> migrateReferralCodes() async {
    final usersSnapshot = await _db.collection('users').get();
    for (var doc in usersSnapshot.docs) {
      String email = doc.data()['email'] ?? "";
      if (email.isNotEmpty) await doc.reference.update({'referralCode': email.toLowerCase().trim()});
    }
  }

  // --- 🛡️ GÜVEN OYLAMASI VE OTOMATİK DENETİM ---

  Future<bool> submitTrustVote({
    required ListingModel listing,
    required String voterId,
    required bool isPositive,
    String? reason,
    File? evidenceImage,
  }) async {
    try {
      final listingRef = _db.collection('listings').doc(listing.id);
      String? evidenceUrl;
      if (evidenceImage != null) {
        File compressedEvidence = await _compressFile(evidenceImage, quality: 60, minWidth: 800);
        final ref = FirebaseStorage.instance.ref().child('reports').child('evidence_${listing.id}_$voterId.jpg');
        await ref.putFile(compressedEvidence);
        evidenceUrl = await ref.getDownloadURL();
      }
      await listingRef.update({'votersWhoReported': FieldValue.arrayUnion([voterId])});
      if (isPositive) {
        await listingRef.update({'positiveVotes': FieldValue.increment(1)});
      } else {
        await listingRef.update({'negativeVotes': FieldValue.increment(1)});
        await _db.collection('reports').add({
          'listingId': listing.id,
          'reportedUserId': listing.ownerId,
          'reporterId': voterId,
          'reason': reason,
          'evidenceUrl': evidenceUrl,
          'timestamp': FieldValue.serverTimestamp(),
        });
        sendNotification(
          targetUserId: listing.ownerId, 
          title: "İlanın Raporlandı ⚠️", 
          body: "Bir kullanıcı ilanını '$reason' sebebiyle güvenli bulmadı. Lütfen kontrol et.", 
          type: "trust",
          relatedId: listing.id
        );
      }
      final updatedSnap = await listingRef.get();
      int negCount = updatedSnap.data()?['negativeVotes'] ?? 0;
      int posCount = updatedSnap.data()?['positiveVotes'] ?? 0;
      double netRiskScore = negCount - (posCount / 3);
      if (netRiskScore >= 2 && netRiskScore < 3) {
        sendNotification(
          targetUserId: listing.ownerId,
          title: "ACİL: İlanın Riskli! 🚨",
          body: "İlanın 'Riskli' seviyesine ulaştı. Bir olumsuz oy daha alırsa otomatik silinecek.",
          type: "trust",
          relatedId: listing.id
        );
      }
      if (netRiskScore >= 3) {
        await listingRef.delete();
        await applyPenalty(listing.ownerId);
        sendNotification(
          targetUserId: listing.ownerId,
          title: "İlanın Kaldırıldı ⛔",
          body: "Topluluk denetimi sonucu ilanın güvenli bulunmadı ve sistemden silindi.",
          type: "trust",
          relatedId: null
        );
        return true; 
      }
      return false; 
    } catch (e) {
      debugPrint("Oylama hatası: $e");
      return false;
    }
  }

  Future<void> applyPenalty(String userId) async {
    final userRef = _db.collection('users').doc(userId);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      if (!snapshot.exists) return;
      int nextPenalties = (snapshot.data()?['penaltyCount'] ?? 0) + 1;
      List<String> badges = List<String>.from(snapshot.data()?['badges'] ?? []);
      bool canPost = true;
      if (nextPenalties == 1) { badges.add("⚠️ Güvensiz"); }
      else if (nextPenalties == 2) { badges.remove("⚠️ Güvensiz"); badges.add("🚫 Riskli"); }
      else if (nextPenalties >= 3) { badges.remove("🚫 Riskli"); badges.add("💀 Engelli"); canPost = false; }
      transaction.update(userRef, {'penaltyCount': nextPenalties, 'badges': badges, 'canPostListing': canPost});
    });
  }

  Future<void> _checkAndRepairTrust(String userId) async {
    final userRef = _db.collection('users').doc(userId);
    final snap = await userRef.get();
    if (!snap.exists) return;
    int penaltyCount = snap.data()?['penaltyCount'] ?? 0;
    List<String> badges = List<String>.from(snap.data()?['badges'] ?? []);
    if (penaltyCount > 0) {
      int newPenaltyCount = penaltyCount - 1;
      if (newPenaltyCount == 0) badges.remove("⚠️ Güvensiz");
      if (newPenaltyCount == 1) { badges.remove("🚫 Riskli"); if (!badges.contains("⚠️ Güvensiz")) badges.add("⚠️ Güvensiz"); }
      await userRef.update({'penaltyCount': newPenaltyCount, 'badges': badges, 'canPostListing': true});
    }
  }

  // --- 3. GÜVENLİ DÖNGÜ (ESCROW) VE İLAN İŞLEMLERİ ---

  Future<void> createListingWithEscrow(ListingModel l) async {
    final userRef = _db.collection('users').doc(l.ownerId);
    final adminRef = _db.collection('users').doc(adminId);
    await _db.runTransaction((tx) async {
      DocumentSnapshot userSnap = await tx.get(userRef);
      int currentPoints = userSnap['totalPoints'] ?? 0;
      int required = (l.type == ListingType.seeking) ? (l.points + 1) : 1;
      if (currentPoints < required) throw Exception("Yetersiz puan!");
      if (l.type == ListingType.seeking) {
        tx.update(userRef, {'totalPoints': currentPoints - required, 'reservedPoints': FieldValue.increment(l.points)});
      } else { tx.update(userRef, {'totalPoints': currentPoints - 1}); }
      tx.update(adminRef, {'totalPoints': FieldValue.increment(1)});
      tx.set(_db.collection('listings').doc(l.id), l.toMap());
    });
  }

  // 🟢 EKSİK OLAN VE GERİ EKLENEN METODLAR BURADA:
  
  // 1. applyToListing (Başvuru Yapma)
  Future<void> applyToListing(String lid, String uid) async {
    final timestamp = FieldValue.serverTimestamp();
    final listingRef = _db.collection('listings').doc(lid);
    
    final listingSnap = await listingRef.get();
    
    await _db.runTransaction((tx) async {
      tx.set(listingRef.collection('applications').doc(uid), {'id': uid, 'applicantId': uid, 'listingId': lid, 'status': 'pending', 'timestamp': timestamp, 'ownerCompleted': false, 'applicantCompleted': false});
      tx.update(listingRef, {'applicantCount': FieldValue.increment(1)});
      tx.set(_db.collection('users').doc(uid).collection('my_applications').doc(lid), {'listingId': lid, 'status': 'pending', 'timestamp': timestamp});
    });

    if (listingSnap.exists) {
      final ownerId = listingSnap.data()?['ownerId'];
      if (ownerId != null) {
        sendNotification(
          targetUserId: ownerId, 
          title: "Yeni Başvuru! 🚀", 
          body: "İlanına biri başvurdu, hemen incele.", 
          type: "application",
          relatedId: lid
        );
      }
    }
  }

  // 2. approveApplication (Başvuruyu Onaylama)
  Future<void> approveApplication(String lid, String uid) async {
    await _db.collection('listings').doc(lid).update({'status': 'selected', 'acceptedApplicantId': uid});
    await _db.collection('listings').doc(lid).collection('applications').doc(uid).update({'status': 'approved'});
    await _db.collection('users').doc(uid).collection('my_applications').doc(lid).update({'status': 'approved'});
    
    sendNotification(
      targetUserId: uid, 
      title: "Müjde! Seçildin 🎉", 
      body: "Başvurun onaylandı. Detayları konuşmak için ilana git.", 
      type: "approval",
      relatedId: lid
    );
  }

  // 3. cancelAgreement (Anlaşmayı İptal Etme)
  Future<void> cancelAgreement(String lid, String applicantId) async {
    await _db.runTransaction((tx) async {
      tx.update(_db.collection('listings').doc(lid), {'status': 'open', 'acceptedApplicantId': null});
      tx.update(_db.collection('listings').doc(lid).collection('applications').doc(applicantId), {'status': 'rejected'});
      tx.update(_db.collection('users').doc(applicantId).collection('my_applications').doc(lid), {'status': 'rejected'});
    });
  }

  // 4. markAsCompleted (İşlemi Tamamlama)
  Future<void> markAsCompleted(String lid, String aid, bool isOwner) async {
    final appRef = _db.collection('listings').doc(lid).collection('applications').doc(aid);
    await appRef.update(isOwner ? {'ownerCompleted': true} : {'applicantCompleted': true});
    final sn = await appRef.get();
    
    if (sn.data()?['ownerCompleted'] == true && sn.data()?['applicantCompleted'] == true) {
      await _db.runTransaction((tx) async {
        DocumentSnapshot lDoc = await tx.get(_db.collection('listings').doc(lid));
        final l = ListingModel.fromMap(lDoc.data() as Map<String, dynamic>);
        
        String seekerId = (l.type == ListingType.seeking) ? l.ownerId : aid;
        String helperId = (l.type == ListingType.seeking) ? aid : l.ownerId;
        int comm = (l.points * 0.1).round();
        
        tx.update(_db.collection('users').doc(seekerId), {'reservedPoints': FieldValue.increment(-l.points), 'successfulHelps': FieldValue.increment(1), 'kulaScore': FieldValue.increment(5)});
        tx.update(_db.collection('users').doc(helperId), {'totalPoints': FieldValue.increment(l.points - comm), 'successfulSupports': FieldValue.increment(1), 'kulaScore': FieldValue.increment(15)});
        tx.update(_db.collection('users').doc(adminId), {'totalPoints': FieldValue.increment(comm)});
        tx.update(_db.collection('listings').doc(lid), {'status': 'completed'});
        tx.update(appRef, {'status': 'completed'});
        tx.update(_db.collection('users').doc(aid).collection('my_applications').doc(lid), {'status': 'completed'});
        
        _checkAndRepairTrust(helperId);

        await sendNotification(
          targetUserId: helperId, 
          title: "Harikasın! 🎉", 
          body: "Yardımlaşma tamamlandı, ${l.points - comm} KP hesabına yattı!", 
          type: "approval",
          relatedId: lid
        );
      });

      DocumentSnapshot lDoc = await _db.collection('listings').doc(lid).get();
      final l = ListingModel.fromMap(lDoc.data() as Map<String, dynamic>);
      String helperId = (l.type == ListingType.seeking) ? aid : l.ownerId;
      _checkRankAndNotify(helperId);
    }
  }

  Future<void> _checkRankAndNotify(String userId) async {
    try {
      final userDoc = await _db.collection('users').doc(userId).get();
      if (!userDoc.exists) return;
      final user = UserModel.fromMap(userDoc.data()!);
      if (user.location == null) return; 

      final allUsersSnap = await _db.collection('users').get();
      List<UserModel> allUsers = allUsersSnap.docs.map((d) => UserModel.fromMap(d.data())).toList();

      allUsers.sort((a, b) => b.kulaScore.compareTo(a.kulaScore)); 

      final Map<int, String> ranges = {
        500: "Sokağın Kahramanı 🏠", 
        2000: "Mahallenin Gözbebeği 🏘️",
        20000: "Semtin Gururu 🏙️",      
        100000: "Şehrin Efsanesi 🌆",    
        20000000: "İyilik Şampiyonu 🌍" 
      };

      for (var range in ranges.entries) {
        int radiusMeters = range.key;
        String title = range.value;

        List<UserModel> usersInRadius = allUsers.where((u) {
          if (u.location == null) return false;
          double dist = Geolocator.distanceBetween(
            user.location!.latitude, user.location!.longitude,
            u.location!.latitude, u.location!.longitude
          );
          return dist <= radiusMeters;
        }).toList();

        int myRank = usersInRadius.indexWhere((u) => u.uid == userId) + 1;

        if (myRank > 0 && myRank <= 3) {
          await sendNotification(
            targetUserId: userId,
            title: "Tebrikler! $title Oldun 👑",
            body: "Bu bölgedeki en yüksek puana sahip $myRank. kişisin. Liderlik kürsüsü senin!",
            type: "approval",
            relatedId: "leaderboard",
          );
          break; 
        } else if (myRank > 3 && myRank <= 10) {
          int scoreOf3rd = usersInRadius[2].kulaScore;
          int myScore = user.kulaScore;
          int diff = scoreOf3rd - myScore + 1;

          await sendNotification(
            targetUserId: userId,
            title: "Kürsüye Çok Yakınsın! 🚀",
            body: "$title olmak için sadece $diff puana ihtiyacın var. Hadi, bir iyilik daha yap!",
            type: "system",
            relatedId: "leaderboard",
          );
          break;
        }
      }
    } catch (e) {
      debugPrint("Gamification Hatası: $e");
    }
  }

  // --- 4. LİSTELEME VE SORGULAR ---

  Stream<List<ListingModel>> getListings() {
    return _db.collection('listings').orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((d) => ListingModel.fromMap(d.data())).where((l) => l.status == ListingStatus.open).toList();
    });
  }

  Future<void> updateListing(ListingModel l) async => await _db.collection('listings').doc(l.id).update(l.toMap());

  Future<void> deleteListing(String lid) async => await _db.collection('listings').doc(lid).delete();

  Stream<List<ListingModel>> getMyListings(String uid) {
    return _db.collection('listings').where('ownerId', isEqualTo: uid).snapshots().map((s) => 
      s.docs.map((d) => ListingModel.fromMap(d.data())).toList());
  }

  Stream<List<Map<String, dynamic>>> getMyApplications(String uid) {
    return _db.collection('users').doc(uid).collection('my_applications').snapshots().map((s) => 
      s.docs.map((d) => d.data()).toList());
  }

  Stream<List<Map<String, dynamic>>> getApplications(String lid) {
    return _db.collection('listings').doc(lid).collection('applications').snapshots().map((s) => 
      s.docs.map((d) => d.data()).toList());
  }

  Future<ListingModel?> getListingById(String id) async {
    var d = await _db.collection('listings').doc(id).get();
    return (d.exists && d.data() != null) ? ListingModel.fromMap(d.data()!) : null;
  }

  Stream<List<ListingModel>> getCompletedInteractions(String uid) {
    return _db.collection('listings').where('status', isEqualTo: 'completed').snapshots().map((s) => 
      s.docs.map((d) => ListingModel.fromMap(d.data())).where((l) => l.ownerId == uid || l.acceptedApplicantId == uid).toList());
  }

  int calculateKulaScore({required int supports, required int helps, required int points}) {
    double score = (supports * 15) + (helps * 5) + (points / 10);
    if ((supports - helps).abs() <= 2 && (supports + helps) > 5) score += 25;
    return score.round();
  }

  // --- 🔔 4. BİLDİRİM SİSTEMİ ---

  Future<void> sendNotification({
    required String targetUserId,
    required String title,
    required String body,
    required String type,
    String? relatedId,
  }) async {
    await _db.collection('users').doc(targetUserId).collection('notifications').add({
      'targetUserId': targetUserId,
      'title': title,
      'body': body,
      'type': type,
      'relatedId': relatedId,
      'isRead': false,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<int> getUnreadNotificationCount(String uid) {
    return _db.collection('users').doc(uid).collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((sn) => sn.docs.length);
  }

  Stream<List<NotificationModel>> getUserNotifications(String uid) {
    return _db.collection('users').doc(uid).collection('notifications')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((sn) => sn.docs.map((d) => NotificationModel.fromMap(d.data(), d.id)).toList());
  }

  Future<void> markNotificationAsRead(String uid, String notificationId) async {
    await _db.collection('users').doc(uid).collection('notifications').doc(notificationId).update({'isRead': true});
  }

  // --- 💬 5. YORUM SİSTEMİ ---

  Future<void> addComment(String listingId, String userId, String userName, String text) async {
    await _db.collection('listings').doc(listingId).collection('comments').add({
      'userId': userId,
      'userName': userName,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> getComments(String listingId) {
    return _db
        .collection('listings')
        .doc(listingId)
        .collection('comments')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((sn) => sn.docs.map((d) => d.data()).toList());
  }

  // --- 📸 6. HESAP VE PROFİL YÖNETİMİ ---

  Future<String?> uploadProfilePhoto(File imageFile, String uid) async {
    try {
      File compressedFile = await _compressFile(imageFile, quality: 50, minWidth: 512);
      String fileName = 'profile_$uid.jpg';
      final ref = FirebaseStorage.instance.ref().child('profile_images').child(fileName);
      await ref.putFile(compressedFile, SettableMetadata(contentType: 'image/jpeg'));
      String downloadUrl = await ref.getDownloadURL();
      String urlWithTimestamp = "$downloadUrl?t=${DateTime.now().millisecondsSinceEpoch}";
      await _db.collection('users').doc(uid).update({'profileImageUrl': urlWithTimestamp});
      return urlWithTimestamp;
    } catch (e) {
      debugPrint("Fotoğraf yükleme hatası: $e");
      return null;
    }
  }

  Future<void> setAccountStatus(String uid, String status) async {
    await _db.collection('users').doc(uid).update({
      'accountStatus': status,
      'lastActiveAt': FieldValue.serverTimestamp(),
    });

    if (status == 'passive' || status == 'deleted') {
      final listings = await _db.collection('listings')
          .where('ownerId', isEqualTo: uid)
          .where('status', isEqualTo: 'open')
          .get();

      WriteBatch batch = _db.batch();
      for (var doc in listings.docs) {
        batch.update(doc.reference, {'status': 'passive'});
      }
      await batch.commit();
    }
  }
}