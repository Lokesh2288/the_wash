import 'package:cloud_firestore/cloud_firestore.dart';

class PromoCode {
  final String id;
  final String code;
  final String title;
  final String discountType;
  final double discountValue;
  final double maxDiscount;
  final double minOrderValue;
  final bool firstBookingOnly;
  final bool isActive;
  final int usageLimit;
  final int usedCount;
  final int perUserLimit;
  final Timestamp expiryDate;
  final List<String> applicableServices;

  PromoCode({
    required this.id,
    required this.code,
    required this.title,
    required this.discountType,
    required this.discountValue,
    required this.maxDiscount,
    required this.minOrderValue,
    required this.firstBookingOnly,
    required this.isActive,
    required this.usageLimit,
    required this.usedCount,
    required this.perUserLimit,
    required this.expiryDate,
    required this.applicableServices,
  });

  factory PromoCode.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return PromoCode(
      id: doc.id,
      code: data['code'] ?? '',
      title: data['title'] ?? '',
      discountType: data['discountType'] ?? 'percentage',
      discountValue: (data['discountValue'] ?? 0).toDouble(),
      maxDiscount: (data['maxDiscount'] ?? 0).toDouble(),
      minOrderValue: (data['minOrderValue'] ?? 0).toDouble(),
      firstBookingOnly: data['firstBookingOnly'] ?? false,
      isActive: data['isActive'] ?? true,
      usageLimit: data['usageLimit'] ?? 0,
      usedCount: data['usedCount'] ?? 0,
      perUserLimit: data['perUserLimit'] ?? 1,
      expiryDate: data['expiryDate'] ?? Timestamp.now(),
      applicableServices:
      List<String>.from(data['applicableServices'] ?? []),
    );
  }
}