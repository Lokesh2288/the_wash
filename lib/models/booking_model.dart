import 'package:cloud_firestore/cloud_firestore.dart';

import 'address_model.dart';
import 'booking_addon_model.dart';
import 'booking_category_model.dart';
import 'booking_package_model.dart';

///------------------------------------------------------------
/// Booking Status
///------------------------------------------------------------
enum BookingStatus {
  pending,
  searching_agent,
  assigned,
  accepted,
  on_the_way,
  at_location,
  in_progress,
  payment,
  completed,
  cancelled,
}

///------------------------------------------------------------
/// Payment Status
///------------------------------------------------------------
enum PaymentStatus {
  pending,
  paid,
  failed,
  refunded,
  completed,
}

PaymentStatus _PaymentStatusFromString(dynamic value) {
  final text = (value ?? '').toString().trim().toLowerCase();

  switch (text) {
    case 'pending':
      return PaymentStatus.pending;

    case 'paid':
      return PaymentStatus.paid;

    case 'failed':
      return PaymentStatus.failed;

    case 'refunded':
      return PaymentStatus.refunded;

    case 'completed':
      return PaymentStatus.completed;

    default:
      return PaymentStatus.pending;
  }
}

///------------------------------------------------------------
/// Payment Method
///------------------------------------------------------------
enum PaymentMethod {
  online,
  cash,
  upi,
  creditDebitCard,
}

PaymentMethod _paymentMethodFromString(dynamic value) {
  final text = (value ?? '').toString().trim().toLowerCase();

  switch (text) {
    case 'upi':
      return PaymentMethod.upi;

    case 'cash':
      return PaymentMethod.cash;

    case 'online':
      return PaymentMethod.online;

    case 'credit / debit card':
    case 'credit card':
    case 'debit card':
    case 'card':
    case 'creditdebitcard':
      return PaymentMethod.creditDebitCard;

    default:
      return PaymentMethod.online;
  }
}

///------------------------------------------------------------
/// Booking Model
///------------------------------------------------------------
class BookingModel {
  //------------------------------------------------------------
  // Identity
  //------------------------------------------------------------

  final String id;

  final String bookingNumber;

  //------------------------------------------------------------
  // Customer
  //------------------------------------------------------------

  final String userId;

  //------------------------------------------------------------
  // Service
  //------------------------------------------------------------

  final String serviceId;

  final String serviceName;

  final BookingPackageModel? package;

  final List<BookingCategoryModel> categories;

  final List<BookingAddonModel> addons;

  //------------------------------------------------------------
  // Address
  //------------------------------------------------------------

  final AddressModel address;

  //------------------------------------------------------------
  // Schedule
  //------------------------------------------------------------

  final DateTime serviceDate;

  final String timeSlot;

  //------------------------------------------------------------
  // Pricing
  //------------------------------------------------------------

  final double subtotal;

  final double discount;

  final double gst;

  final double totalAmount;

  //------------------------------------------------------------
  // Payment
  //------------------------------------------------------------

  final PaymentMethod paymentMethod;

  final PaymentStatus paymentStatus;

  //------------------------------------------------------------
  // Booking
  //------------------------------------------------------------

  final BookingStatus status;

  //------------------------------------------------------------
  // Assignment
  //------------------------------------------------------------

  final String? assignedAgentId;

  //------------------------------------------------------------
  // Invoice
  //------------------------------------------------------------

  final String? invoiceId;

  //------------------------------------------------------------
  // Reminder
  //------------------------------------------------------------

  final bool reminderEnabled;

  //------------------------------------------------------------
  // Notes
  //------------------------------------------------------------

  final String? notes;

  //------------------------------------------------------------
  // Metadata
  //------------------------------------------------------------

  final DateTime createdAt;

  final DateTime? updatedAt;

  //------------------------------------------------------------
  // Constructor
  //------------------------------------------------------------

  const BookingModel({
    required this.id,
    required this.bookingNumber,
    required this.userId,
    required this.serviceId,
    required this.serviceName,
    this.package,
    this.categories = const [],
    this.addons = const [],
    required this.address,
    required this.serviceDate,
    required this.timeSlot,
    required this.subtotal,
    this.discount = 0,
    this.gst = 0,
    required this.totalAmount,
    this.paymentMethod = PaymentMethod.online,
    this.paymentStatus = PaymentStatus.pending,
    this.status = BookingStatus.pending,
    this.assignedAgentId,
    this.invoiceId,
    this.reminderEnabled = false,
    this.notes,
    required this.createdAt,
    this.updatedAt,
  });

  //------------------------------------------------------------
// From Firestore
//------------------------------------------------------------

  factory BookingModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc,) {
    final data = doc.data() ?? {};

    return BookingModel.fromMap(
      data,
      documentId: doc.id,
    );
  }

  ///------------------------------------------------------------
  /// From Map
  ///------------------------------------------------------------

  factory BookingModel.fromMap(Map<String, dynamic> map, {
    String? documentId,
  }) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;

      if (value is Timestamp) {
        return value.toDate();
      }

      if (value is DateTime) {
        return value;
      }

      if (value is String) {
        return DateTime.tryParse(value);
      }

      return null;
    }

    double parseDouble(dynamic value) {
      if (value == null) return 0;

      if (value is int) {
        return value.toDouble();
      }

      if (value is double) {
        return value;
      }

      return double.tryParse(
        value.toString(),
      ) ??
          0;
    }

    List<BookingAddonModel> parseAddons() {
      final list = map['addons'];

      if (list is! List) {
        return [];
      }

      return list
          .whereType<Map>()
          .map(
            (e) =>
            BookingAddonModel.fromMap(
              Map<String, dynamic>.from(e),
            ),
      )
          .toList();
    }

    List<BookingCategoryModel> parseCategories() {
      final list = map['categories'];

      if (list is! List) {
        return [];
      }

      return list
          .whereType<Map>()
          .map(
            (e) =>
            BookingCategoryModel.fromMap(
              Map<String, dynamic>.from(e),
            ),
      )
          .toList();
    }

    return BookingModel(
      //--------------------------------------------------------
      // Identity
      //--------------------------------------------------------

      id: documentId ??
          map['id']?.toString() ??
          '',

      bookingNumber:
      map['bookingNumber'] ??
          '',

      //--------------------------------------------------------
      // Customer
      //--------------------------------------------------------

      userId: map['userId'] ?? '',

      //--------------------------------------------------------
      // Service
      //--------------------------------------------------------

      serviceId:
      map['serviceId'] ?? '',

      serviceName:
      map['serviceName'] ?? '',

      package:
      map['package'] != null
          ? BookingPackageModel.fromMap(
        Map<String, dynamic>.from(
          map['package'],
        ),
      )
          : null,

      categories: parseCategories(),

      addons: parseAddons(),

      //--------------------------------------------------------
      // Address
      //--------------------------------------------------------

      address: AddressModel.fromMap(
        Map<String, dynamic>.from(
          map['address'] ?? {},
        ),
      ),

      //--------------------------------------------------------
      // Schedule
      //--------------------------------------------------------

      serviceDate:
      parseDate(
        map['serviceDate'],
      ) ??
          DateTime.now(),

      timeSlot:
      map['timeSlot'] ?? '',

      //--------------------------------------------------------
      // Pricing
      //--------------------------------------------------------

      subtotal:
      parseDouble(
        map['subtotal'],
      ),

      discount:
      parseDouble(
        map['discount'],
      ),

      gst: parseDouble(
        map['gst'],
      ),

      totalAmount:
      parseDouble(
        map['totalAmount'],
      ),

      //--------------------------------------------------------
      // Payment
      //--------------------------------------------------------

      paymentMethod: _paymentMethodFromString(
        map['paymentMethod'],
      ),

      paymentStatus: _PaymentStatusFromString(
        map['paymentStatus'],
      ),

      //--------------------------------------------------------
      // Booking
      //--------------------------------------------------------

      status: BookingStatus.values.byName(
        map['status'] ??
            BookingStatus.pending.name,
      ),

      //--------------------------------------------------------
      // Assignment
      //--------------------------------------------------------

      assignedAgentId:
      map['assignedAgentId'],

      //--------------------------------------------------------
      // Invoice
      //--------------------------------------------------------

      invoiceId:
      map['invoiceId'],

      //--------------------------------------------------------
      // Reminder
      //--------------------------------------------------------

      reminderEnabled:
      map['reminderEnabled'] ??
          false,

      //--------------------------------------------------------
      // Notes
      //--------------------------------------------------------

      notes: map['notes'],

      //--------------------------------------------------------
      // Metadata
      //--------------------------------------------------------

      createdAt:
      parseDate(
        map['createdAt'],
      ) ??
          DateTime.now(),

      updatedAt:
      parseDate(
        map['updatedAt'],
      ),
    );
  }

  //------------------------------------------------------------
// To Map
//------------------------------------------------------------

  Map<String, dynamic> toMap() {
    return {
      //--------------------------------------------------------
      // Identity
      //--------------------------------------------------------

      'id': id,
      'bookingNumber': bookingNumber,

      //--------------------------------------------------------
      // Customer
      //--------------------------------------------------------

      'userId': userId,

      //--------------------------------------------------------
      // Service
      //--------------------------------------------------------

      'serviceId': serviceId,
      'serviceName': serviceName,

      'package': package?.toMap(),

      'categories': categories
          .map((e) => e.toMap())
          .toList(),

      'addons': addons
          .map((e) => e.toMap())
          .toList(),

      //--------------------------------------------------------
      // Address
      //--------------------------------------------------------

      'address': address.toMap(),

      //--------------------------------------------------------
      // Schedule
      //--------------------------------------------------------

      'serviceDate':
      Timestamp.fromDate(serviceDate),

      'timeSlot': timeSlot,

      //--------------------------------------------------------
      // Pricing
      //--------------------------------------------------------

      'subtotal': subtotal,
      'discount': discount,
      'gst': gst,
      'totalAmount': totalAmount,

      //--------------------------------------------------------
      // Payment
      //--------------------------------------------------------

      'paymentMethod':
      paymentMethod.name,

      'paymentStatus':
      paymentStatus.name,

      //--------------------------------------------------------
      // Booking
      //--------------------------------------------------------

      'status': status.name,

      //--------------------------------------------------------
      // Assignment
      //--------------------------------------------------------

      'assignedAgentId':
      assignedAgentId,

      //--------------------------------------------------------
      // Invoice
      //--------------------------------------------------------

      'invoiceId': invoiceId,

      //--------------------------------------------------------
      // Reminder
      //--------------------------------------------------------

      'reminderEnabled':
      reminderEnabled,

      //--------------------------------------------------------
      // Notes
      //--------------------------------------------------------

      'notes': notes,

      //--------------------------------------------------------
      // Metadata
      //--------------------------------------------------------

      'createdAt':
      Timestamp.fromDate(createdAt),

      'updatedAt': updatedAt == null
          ? null
          : Timestamp.fromDate(updatedAt!),
    };
  }

  //------------------------------------------------------------
// Copy With
//------------------------------------------------------------

  BookingModel copyWith({
    String? id,
    String? bookingNumber,
    String? userId,
    String? serviceId,
    String? serviceName,
    BookingPackageModel? package,
    List<BookingCategoryModel>? categories,
    List<BookingAddonModel>? addons,
    AddressModel? address,
    DateTime? serviceDate,
    String? timeSlot,
    double? subtotal,
    double? discount,
    double? gst,
    double? totalAmount,
    PaymentMethod? paymentMethod,
    PaymentStatus? paymentStatus,
    BookingStatus? status,
    String? assignedAgentId,
    String? invoiceId,
    bool? reminderEnabled,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BookingModel(
      id: id ?? this.id,
      bookingNumber: bookingNumber ?? this.bookingNumber,
      userId: userId ?? this.userId,
      serviceId: serviceId ?? this.serviceId,
      serviceName: serviceName ?? this.serviceName,
      package: package ?? this.package,
      categories: categories ?? this.categories,
      addons: addons ?? this.addons,
      address: address ?? this.address,
      serviceDate: serviceDate ?? this.serviceDate,
      timeSlot: timeSlot ?? this.timeSlot,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      gst: gst ?? this.gst,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      status: status ?? this.status,
      assignedAgentId: assignedAgentId ?? this.assignedAgentId,
      invoiceId: invoiceId ?? this.invoiceId,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}