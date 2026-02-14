import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../models/notification_model.dart';
import 'listing_detail_screen.dart'; // Yönlendirme için
import 'package:intl/intl.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Giriş yapmalısın")));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Bildirimler", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: DatabaseService().getUserNotifications(user.uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final notifs = snapshot.data!;
          
          if (notifs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_off_outlined, size: 60, color: Colors.grey.shade300),
                  const SizedBox(height: 10),
                  const Text("Henüz bildirim yok", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: notifs.length,
            separatorBuilder: (c, i) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final n = notifs[index];
              return Container(
                color: n.isRead ? Colors.white : const Color(0xFF2A9D8F)..withValues(alpha:0.05), // Okunmamışsa hafif yeşil
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getIconColor(n.type)..withValues(alpha:0.1),
                    child: Icon(_getIcon(n.type), color: _getIconColor(n.type), size: 20),
                  ),
                  title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.body),
                      const SizedBox(height: 4),
                      Text(DateFormat('dd MMM HH:mm').format(n.timestamp), style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                    ],
                  ),
                  onTap: () async {
                    // 1. Okundu yap
                    await DatabaseService().markNotificationAsRead(user.uid, n.id);
                    
                    // 2. Yönlendir
                    if (n.relatedId != null && n.type != 'system') {
                      if (n.type == 'listing' || n.type == 'application') {
                        // İlana gitmek için önce ilanı çekmemiz lazım
                        final listing = await DatabaseService().getListingById(n.relatedId!);
                        if (listing != null && context.mounted) {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: listing)));
                        }
                      }
                      // Profil yönlendirmesi vb. buraya eklenebilir
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  IconData _getIcon(String type) {
    if (type == 'application') return Icons.person_add_alt_1;
    if (type == 'approval') return Icons.verified;
    if (type == 'trust') return Icons.shield;
    return Icons.notifications;
  }

  Color _getIconColor(String type) {
    if (type == 'application') return Colors.blue;
    if (type == 'approval') return Colors.green;
    if (type == 'trust') return Colors.orange;
    return Colors.grey;
  }
}