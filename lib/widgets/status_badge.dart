import 'package:flutter/material.dart';
import '../models/listing_model.dart';

class StatusBadge extends StatelessWidget {
  final ListingStatus status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String text;
    IconData icon;

    switch (status) {
      case ListingStatus.open:
        color = const Color(0xFF2A9D8F);
        text = "YARDIMA AÇIK";
        icon = Icons.volunteer_activism;
        break;
      case ListingStatus.selected:
        color = const Color(0xFF264653);
        text = "SÜREÇTE";
        icon = Icons.sync_rounded;
        break;
      case ListingStatus.completed:
        color = Colors.grey.shade600;
        text = "TAMAMLANDI";
        icon = Icons.verified;
        break;
      case ListingStatus.passive:
        color = const Color(0xFFE76F51);
        text = "YAYINDA DEĞİL";
        icon = Icons.pause_circle_filled;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color..withValues(alpha:0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color..withValues(alpha:0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}