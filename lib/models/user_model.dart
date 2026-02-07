class UserModel {
  final String uid, email;
  final String? displayName, photoUrl, phoneNumber, address, education, profession;
  final int totalPoints;
  final List<String> skills;
  final List<String> badges;
  final double rating;
  final int totalRatings;
  final Map<String, dynamic>? location;
  final String? referredBy;
  final bool isProfileComplete;

  UserModel({
    required this.uid, required this.email, this.displayName, this.photoUrl,
    this.phoneNumber, this.address, this.education, this.profession,
    this.totalPoints = 0, this.skills = const [], this.badges = const [],
    this.rating = 0.0, this.totalRatings = 0, this.location, this.referredBy,
    this.isProfileComplete = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid, 'email': email, 'displayName': displayName, 'photoUrl': photoUrl,
      'phoneNumber': phoneNumber, 'address': address, 'education': education,
      'profession': profession, 'totalPoints': totalPoints, 'skills': skills,
      'badges': badges, 'rating': rating, 'totalRatings': totalRatings,
      'location': location, 'referredBy': referredBy, 'isProfileComplete': isProfileComplete,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '', email: map['email'] ?? '', displayName: map['displayName'],
      photoUrl: map['photoUrl'], phoneNumber: map['phoneNumber'], address: map['address'],
      education: map['education'], profession: map['profession'], totalPoints: map['totalPoints'] ?? 0,
      skills: List<String>.from(map['skills'] ?? []), badges: List<String>.from(map['badges'] ?? []),
      rating: (map['rating'] ?? 0.0).toDouble(), totalRatings: map['totalRatings'] ?? 0,
      location: map['location'], referredBy: map['referredBy'], isProfileComplete: map['isProfileComplete'] ?? false,
    );
  }
}
