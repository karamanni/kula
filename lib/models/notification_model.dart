import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String targetUserId; // Bildirimin gideceği kişi
  final String title;        // Başlık (Örn: Başvuru Var!)
  final String body;         // İçerik (Örn: Mehmet ilanına başvurdu)
  final String type;         // 'application', 'approval', 'system', 'trust'
  final String? relatedId;   // İlan ID'si veya User ID'si (Yönlendirme için)
  final bool isRead;         // Okundu mu?
  final DateTime timestamp;

  NotificationModel({
    required this.id,
    required this.targetUserId,
    required this.title,
    required this.body,
    required this.type,
    this.relatedId,
    this.isRead = false,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'targetUserId': targetUserId,
      'title': title,
      'body': body,
      'type': type,
      'relatedId': relatedId,
      'isRead': isRead,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map, String docId) {
    return NotificationModel(
      id: docId,
      targetUserId: map['targetUserId'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      type: map['type'] ?? 'system',
      relatedId: map['relatedId'],
      isRead: map['isRead'] ?? false,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }
}