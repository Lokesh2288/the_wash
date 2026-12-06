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

  /// Complete Firestore document data.
  ///
  /// This keeps optional promo fields (description, shortDescription,
  /// badgeText, termsAndConditions, etc.) available to shared UI components.
  final Map<String, dynamic> rawData;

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
    this.rawData = const <String, dynamic>{},
  });

  factory PromoCode.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    double getDouble(String key) {
      final value = data[key];

      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;

      return 0.0;
    }

    int getInt(String key, [int defaultValue = 0]) {
      final value = data[key];

      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? defaultValue;

      return defaultValue;
    }

    Timestamp getExpiryDate() {
      final value = data['expiryDate'];

      if (value is Timestamp) return value;
      if (value is DateTime) return Timestamp.fromDate(value);

      // Keep documents with a missing expiry date visible for inspection.
      return Timestamp.fromDate(DateTime(2100, 1, 1));
    }

    return PromoCode(
      id: doc.id,
      code: data['code']?.toString() ?? '',
      title: data['title']?.toString() ?? '',
      discountType: data['discountType']?.toString() ?? 'percentage',
      discountValue: getDouble('discountValue'),
      maxDiscount: getDouble('maxDiscount'),
      minOrderValue: getDouble('minOrderValue'),
      firstBookingOnly: data['firstBookingOnly'] == true,
      isActive: data['isActive'] != false,
      usageLimit: getInt('usageLimit'),
      usedCount: getInt('usedCount'),
      perUserLimit: getInt('perUserLimit', 1),
      expiryDate: getExpiryDate(),
      applicableServices: (data['applicableServices'] as List?)
          ?.map((e) => e.toString())
          .toList() ??
          [],
      rawData: Map<String, dynamic>.from(data),
    );
  }
}
