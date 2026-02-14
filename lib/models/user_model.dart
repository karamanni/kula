import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid, email;
  final String? displayName, photoUrl, phoneNumber, gender, age, education, profession, address;
  final List<String> skills;
  final List<String> badges;
  final double rating;
  final int ratingCount; // 🟢 Düzeltildi
  final int kulaScore;
  final GeoPoint? location; 
  final String? referredBy;
  final String referralCode; 
  final bool isProfileComplete;
  final int successfulHelps;     
  final int successfulSupports; 
  final int totalPoints;    
  final int reservedPoints; 
  final String? profileImageUrl; 
  final String? accountStatus;

  final int penaltyCount;    
  final bool canPostListing; 

  UserModel({
    required this.uid,
    required this.email,
    required this.referralCode,
    this.displayName,
    this.photoUrl,
    this.phoneNumber,
    this.address,
    this.education,
    this.profession,
    this.kulaScore = 0,
    this.totalPoints = 0,
    this.reservedPoints = 0,
    this.skills = const [],
    this.badges = const [],
    this.rating = 0.0,
    this.ratingCount = 0, // 🟢 Düzeltildi
    this.location, 
    this.referredBy,
    this.isProfileComplete = false,
    this.successfulHelps = 0,
    this.successfulSupports = 0,
    this.penaltyCount = 0,
    this.canPostListing = true,
    this.profileImageUrl, 
    this.accountStatus = 'active',
    this.age,       
    this.gender,    
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'referralCode': referralCode,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'phoneNumber': phoneNumber,
      'address': address,
      'education': education,
      'profession': profession,
      'totalPoints': totalPoints,
      'reservedPoints': reservedPoints,
      'skills': skills,
      'badges': badges,
      'rating': rating,
      'ratingCount': ratingCount, 
      'location': location,
      'kulaScore': kulaScore,
      'referredBy': referredBy,
      'isProfileComplete': isProfileComplete,
      'successfulHelps': successfulHelps,
      'successfulSupports': successfulSupports,
      'penaltyCount': penaltyCount,
      'canPostListing': canPostListing,
      'profileImageUrl': profileImageUrl,
      'accountStatus': accountStatus, 
      'age': age,            
      'gender': gender,      
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      kulaScore: map['kulaScore'] ?? 0, 
      referralCode: map['referralCode'] ?? '', 
      displayName: map['displayName'],
      photoUrl: map['photoUrl'],
      phoneNumber: map['phoneNumber'],
      address: map['address'],
      education: map['education'],
      profession: map['profession'],
      totalPoints: map['totalPoints'] ?? 0,
      reservedPoints: map['reservedPoints'] ?? 0,
      skills: List<String>.from(map['skills'] ?? []),
      badges: List<String>.from(map['badges'] ?? []),
      rating: (map['rating'] ?? 0.0).toDouble(),
      ratingCount: map['ratingCount'] ?? map['totalRatings'] ?? 0, // Eski verileri de destekler
      location: map['location'] as GeoPoint?, 
      referredBy: map['referredBy'],
      isProfileComplete: map['isProfileComplete'] ?? false,
      successfulHelps: map['successfulHelps'] ?? 0,
      successfulSupports: map['successfulSupports'] ?? 0,
      penaltyCount: map['penaltyCount'] ?? 0,
      canPostListing: map['canPostListing'] ?? true,
      profileImageUrl: map['profileImageUrl'],
      accountStatus: map['accountStatus'] ?? 'active',
      age: map['age'],           
      gender: map['gender'],     
    );
  }
}