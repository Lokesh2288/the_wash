import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final String type;
  final bool isRead;
  final String actionType;
  final String actionId;
  final String image;
  final Timestamp? createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.actionType,
    required this.actionId,
    required this.image,
    required this.createdAt,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc,) {
    final data = doc.data() as Map<String, dynamic>;

    return NotificationModel(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      type: data['type'] ?? '',
      isRead: data['isRead'] ?? false,
      actionType: data['actionType'] ?? '',
      actionId: data['actionId'] ?? '',
      image: data['image'] ?? '',
      createdAt: data['createdAt'],
    );
  }
}