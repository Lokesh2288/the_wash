import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SupportCategoryModel {
  final String id;

  /// Display name
  final String name;

  /// Stable key (payment, booking, refund...)
  final String key;

  /// Icon key stored in Firestore
  final String iconKey;

  /// Hex color string (Example: #FF8A00)
  final String color;

  final int sortOrder;

  final bool active;

  final Timestamp? createdAt;

  final Timestamp? updatedAt;

  const SupportCategoryModel({
    required this.id,
    required this.name,
    required this.key,
    required this.iconKey,
    required this.color,
    required this.sortOrder,
    required this.active,
    this.createdAt,
    this.updatedAt,
  });

  factory SupportCategoryModel.empty() {
    return const SupportCategoryModel(
      id: '',
      name: '',
      key: '',
      iconKey: 'help',
      color: '#FF8A00',
      sortOrder: 0,
      active: true,
    );
  }

  factory SupportCategoryModel.fromDocument(
      DocumentSnapshot<Map<String, dynamic>> doc,) {
    return SupportCategoryModel.fromMap(
      doc.data(),
      id: doc.id,
    );
  }

  factory SupportCategoryModel.fromMap(Map<String, dynamic>? map, {
    String id = '',
  }) {
    if (map == null) {
      return SupportCategoryModel.empty();
    }

    return SupportCategoryModel(
      id: id,
      name: map['name'] ?? '',
      key: map['key'] ?? '',
      iconKey: map['iconKey'] ?? 'help',
      color: map['color'] ?? '#FF8A00',
      sortOrder: map['sortOrder'] ?? 0,
      active: map['isActive'] ?? true,
      createdAt: map['createdAt'] as Timestamp?,
      updatedAt: map['updatedAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'key': key,
      'iconKey': iconKey,
      'color': color,
      'sortOrder': sortOrder,
      'isActive': active,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  SupportCategoryModel copyWith({
    String? id,
    String? name,
    String? key,
    String? iconKey,
    String? color,
    int? sortOrder,
    bool? active,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return SupportCategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      key: key ?? this.key,
      iconKey: iconKey ?? this.iconKey,
      color: color ?? this.color,
      sortOrder: sortOrder ?? this.sortOrder,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Color get colorValue {
    try {
      return Color(
        int.parse(
          color.replaceFirst('#', '0xFF'),
        ),
      );
    } catch (_) {
      return const Color(0xFFFF8A00);
    }
  }

  IconData get icon {
    switch (iconKey) {
      case 'booking':
        return Icons.calendar_today_rounded;

      case 'payment':
        return Icons.payments_rounded;

      case 'refund':
        return Icons.account_balance_wallet_rounded;

      case 'invoice':
        return Icons.receipt_long_rounded;

      case 'technician':
        return Icons.support_agent_rounded;

      case 'service':
        return Icons.cleaning_services_rounded;

      case 'reminder':
        return Icons.notifications_active_rounded;

      case 'offer':
        return Icons.local_offer_rounded;

      case 'account':
        return Icons.person_rounded;

      case 'app':
        return Icons.phone_android_rounded;

      default:
        return Icons.help_outline_rounded;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is SupportCategoryModel &&
              runtimeType == other.runtimeType &&
              id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'SupportCategoryModel(id: $id, name: $name, key: $key)';
  }
}
