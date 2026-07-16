import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../models/notification_model.dart';

class NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const NotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
  });

  IconData getIcon() {
    switch (notification.type) {
      case 'booking':
        return Icons.calendar_month_rounded;

      case 'offer':
        return Icons.local_offer_rounded;

      case 'wallet':
        return Icons.account_balance_wallet_rounded;

      case 'payment':
        return Icons.currency_rupee_rounded;

      default:
        return Icons.notifications_rounded;
    }
  }

  Color getColor() {
    switch (notification.type) {
      case 'booking':
        return Colors.blue;

      case 'offer':
        return Colors.orange;

      case 'wallet':
        return Colors.green;

      case 'payment':
        return Colors.purple;

      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final createdAt = notification.createdAt?.toDate();

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: notification.isRead
              ? Colors.white
              : const Color(0xFFF2F7FF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.grey.shade200,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(
                color: getColor().withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                getIcon(),
                color: getColor(),
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      if (!notification.isRead)
                        Container(
                          height: 10,
                          width: 10,
                          decoration: const BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  Text(
                    notification.body,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Colors.grey.shade700,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    createdAt != null
                        ? timeago.format(createdAt)
                        : '',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}