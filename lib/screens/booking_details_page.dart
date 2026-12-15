import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:the_wash/widgets/agent_live_map.dart';
import '../widgets/booking_status_card.dart';
import '../widgets/service_otp_bottom_sheet.dart';
import '../widgets/service_reminder_bottomsheet.dart';
import '../services/invoice_service.dart';
import '../core/services/cancellation_service.dart';
import '../core/models/tax_calculation.dart';
import '../widgets/review_bottom_sheet.dart';
import '../widgets/cancel_booking_bottom_sheet.dart';
import '../widgets/instruction_bottom_sheet.dart';
import '../widgets/promo_details_bottom_sheet.dart';
import '../widgets/agent_details_bottom_sheet.dart';
import 'booking_bottom_sheet.dart';
import 'payment_page.dart';
import 'transaction_history.dart';

Future<DocumentReference<Map<String, dynamic>>?> _resolveAgentReference(
    List<String> identifiers, {String phone = ''}) async {
  final agents = FirebaseFirestore.instance.collection('agents');
  final ids = identifiers
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toSet();
  if (ids.isEmpty && phone
      .trim()
      .isEmpty) return null;

  try {
    // First check each possible Firestore document ID.
    for (final id in ids) {
      final ref = agents.doc(id);
      final doc = await ref.get();
      if (doc.exists) {
        debugPrint('BookingDetails: resolved agent by document ID: $id');
        return ref;
      }
    }

    // The app has both a business-facing agentId (e.g. Agent-MDS-...) and
    // a Firestore documentId. Support either value from the booking.
    for (final id in ids) {
      for (final field in ['documentId', 'agentId']) {
        final result = await agents.where(field, isEqualTo: id).limit(1).get();
        if (result.docs.isNotEmpty) {
          debugPrint('BookingDetails: resolved agent by $field: $id');
          return result.docs.first.reference;
        }
      }
    }

    // Last-resort lookup: the assigned phone is also stored in the agent doc.
    if (phone
        .trim()
        .isNotEmpty) {
      final result = await agents
          .where('phone', isEqualTo: phone.trim())
          .limit(1)
          .get();
      if (result.docs.isNotEmpty) {
        debugPrint('BookingDetails: resolved agent by phone number');
        return result.docs.first.reference;
      }
    }
  } catch (e, st) {
    debugPrint('BookingDetails: agent lookup failed: $e');
    debugPrintStack(stackTrace: st);
  }

  debugPrint('BookingDetails: no agent document matched identifiers: $ids');
  return null;
}

String formatDate(Timestamp? ts) {
  if (ts == null) return "-";
  return DateFormat('dd MMM, hh:mm a').format(ts.toDate());
}

String getServiceImage(String? serviceName) {
  switch (serviceName) {
    case "Car Wash":
      return "assets/animations/on_the_way.gif";
    case "Bike Wash":
      return "assets/animations/on_the_way.gif";
    case "Interior Cleaning":
      return "assets/animations/on_the_way.gif";
    default:
      return "assets/animations/on_the_way.gif";
  }
}

String getCategoryTitle(String? type) {
  switch (type) {
    case "car_wash":
      return "Vehicle Type";
    case "ac_cleaning":
      return "AC Type";
    case "solar_cleaning":
      return "Solar Type";
    case "laundry_service":
      return "Select Items";
    default:
      return "Categories";
  }
}

String _timeAgo(Timestamp? timestamp) {
  if (timestamp == null) return "";

  final date = timestamp.toDate();
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inSeconds < 60) {
    return "just now";
  } else if (diff.inMinutes < 60) {
    return "${diff.inMinutes} min ago";
  } else if (diff.inHours < 24) {
    return "${diff.inHours} hr ago";
  } else if (diff.inDays < 7) {
    return "${diff.inDays} day ago";
  } else if (diff.inDays < 30) {
    return "${(diff.inDays / 7).floor()} wk ago";
  } else if (diff.inDays < 365) {
    return "${(diff.inDays / 30).floor()} mo ago";
  } else {
    return "${(diff.inDays / 365).floor()} yr ago";
  }
}

final bookingProvider =
StreamProvider.family<DocumentSnapshot<Map<String, dynamic>>, String>(
      (ref, bookingId) {
    return FirebaseFirestore.instance
        .collection('bookings')
        .doc(bookingId)
        .snapshots();
  },
);

final selectedPromoProvider = StateProvider.family<Map<String, dynamic>?,
    String>(
        (ref, bookingId) => null);

final promoProvider =
FutureProvider.family<List<Map<String, dynamic>>, String>(
      (ref, serviceId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection("promoCodes")
        .where("isActive", isEqualTo: true)
        .where("applicableServices", arrayContains: serviceId)
        .get();

    String normalize(String value) =>
        value
            .toLowerCase()
            .replaceAll(" ", "")
            .replaceAll("_", "")
            .replaceAll("&", "")
            .trim();

    final promos = <Map<String, dynamic>>[];

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final services = data["applicableServices"];

      if (services is List &&
          services.any((service) =>
          normalize(service.toString()) == normalize(serviceId))) {
        // Keep the complete Firestore document. The previous mapper copied
        // only a few fields, so the bottom sheet never received the new fields.
        promos.add({
          ...data,
          "id": doc.id,
        });
      }
    }

    promos.sort((a, b) {
      final aOrder = (a["displayOrder"] as num?)?.toInt() ?? 999;
      final bOrder = (b["displayOrder"] as num?)?.toInt() ?? 999;
      return aOrder.compareTo(bOrder);
    });

    return promos;
  },
);

double toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is int) return value.toDouble();
  if (value is double) return value;
  return double.tryParse(value.toString()) ?? 0.0;
}


/// Reads both the current Firestore key (`quantity`) and the legacy key (`qty`).
int _bookingItemQuantity(dynamic item) {
  if (item is! Map) return 1;
  final raw = item['quantity'] ?? item['qty'] ?? 1;
  final parsed = raw is num ? raw.toInt() : int.tryParse(raw.toString());
  return (parsed == null || parsed < 1) ? 1 : parsed;
}

/// Firestore category/add-on prices are unit prices. Always calculate the
/// extended line amount as unit price × quantity.
double _bookingItemsSubtotal(List items) {
  return items.fold<double>(0, (total, item) {
    if (item is! Map) return total;
    final price = toDouble(item['price']);
    return total + price * _bookingItemQuantity(item);
  });
}

Map<String, double> _bookingPricingBreakdown(Map<String, dynamic> data) {
  final categories = data['categories'] is List ? data['categories'] as List : <
      dynamic>[];
  final addons = data['addons'] is List ? data['addons'] as List : <dynamic>[];

  final categorySubtotal = _bookingItemsSubtotal(categories);
  final addonSubtotal = _bookingItemsSubtotal(addons);
  final subtotal = categorySubtotal + addonSubtotal;

  return {
    'categorySubtotal': categorySubtotal,
    'addonSubtotal': addonSubtotal,
    'subtotal': subtotal,
  };
}

class BookingDetailsPage extends ConsumerStatefulWidget {
  final String bookingId;

  const BookingDetailsPage({
    super.key,
    required this.bookingId,
  });

  @override
  ConsumerState<BookingDetailsPage> createState() =>
      _BookingDetailsPageState();
}

class _BookingDetailsPageState extends ConsumerState<BookingDetailsPage> {

  bool _reminderBottomSheetShown = false;

  bool _serviceOtpSheetShown = false;
  bool _otpSheetOpen = false;

  bool _serviceStartedToastShown = false;

  String? _lastBookingStatus;

  Future<void> _showEditInstructionDialog(BuildContext context,
      String bookingId,
      String currentInstruction,) async {
    await InstructionBottomSheet.show(
      context: context,
      bookingId: bookingId,
      currentInstruction: currentInstruction,
    );
  }

  Future<bool> hasActiveReminder(Map<String, dynamic> booking,) async {
    final reminderId =
        "${booking["userId"]}_${booking["serviceId"]}";

    final reminderDoc =
    await FirebaseFirestore.instance
        .collection("serviceReminders")
        .doc(reminderId)
        .get();

    if (!reminderDoc.exists) {
      return false;
    }

    final reminderData =
    reminderDoc.data();

    return reminderData?["isEnabled"] == true;
  }

  Future<void> saveServiceReminder({
    required Map<String, dynamic> booking,
    required bool isEnabled,
    required int months,
  }) async {
    final nextDate = DateTime.now().add(
      Duration(days: months * 30),
    );

    final reminderId =
        "${booking["userId"]}_${booking["serviceId"]}";

    final reminderRef = FirebaseFirestore.instance
        .collection("serviceReminders")
        .doc(reminderId);

    final reminderDoc = await reminderRef.get();

    /// Already enabled → don't overwrite
    if (reminderDoc.exists) {
      final reminderData = reminderDoc.data();

      if (reminderData?["isEnabled"] == true) {
        await FirebaseFirestore.instance
            .collection("bookings")
            .doc(widget.bookingId)
            .update({
          "reminderEnabled": true,
          "reminderPopupShown": true,
          "nextReminderDate":
          reminderData?["nextReminderDate"],
        });

        return;
      }
    }

    /// Create or update reminder
    await reminderRef.set({
      "bookingId": widget.bookingId,
      "userId": booking["userId"],
      "serviceId": booking["serviceId"],
      "serviceName": booking["serviceName"],
      "status": isEnabled ? "active" : "disabled",
      "isEnabled": isEnabled,
      "intervalDays": months * 30,
      "nextReminderDate": Timestamp.fromDate(nextDate),
      "notificationSent": false,

      /// Keep original create time if document already exists
      if (!reminderDoc.exists)
        "createdAt": FieldValue.serverTimestamp(),

      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await FirebaseFirestore.instance
        .collection("bookings")
        .doc(widget.bookingId)
        .update({
      "reminderEnabled": isEnabled,
      "reminderPopupShown": true,
      "nextReminderDate": Timestamp.fromDate(nextDate),
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isEnabled
                ? "Reminder enabled successfully"
                : "Reminder disabled successfully",
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bookingAsync =
    ref.watch(bookingProvider(widget.bookingId));
    final reviewAsync = FirebaseFirestore.instance
        .collection('reviews')
        .where('bookingId', isEqualTo: widget.bookingId)
        .limit(1)
        .snapshots();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFFFF),
        elevation: 0,
        centerTitle: true,
        title: const Text("Bookings Details",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: bookingAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (doc) {
          if (!doc.exists) {
            return const Center(
              child: Text("Booking not found"),
            );
          }

          final data = doc.data()!;

          final reminderFuture = hasActiveReminder(data);

          final currentStatus = data["status"] ?? "";

          // Customers can edit instructions until the booking is completed
          // or cancelled. Existing instructions remain visible afterwards.
          final canEditInstructions = ![
            "completed",
            "cancelled",
          ].contains((data["status"] ?? "").toString());

          final hasInstructions =
              (data['instructions'] ?? '')
                  .toString()
                  .trim()
                  .isNotEmpty;

          /// AUTO OPEN SERVICE OTP
          if (
          currentStatus == "at_location" &&
              !_serviceOtpSheetShown
          ) {
            _serviceOtpSheetShown = true;

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;

              _otpSheetOpen = true;

              ServiceOtpBottomSheet.show(
                context,
                otp: data["otp"]?.toString() ?? "",
              ).then((_) {
                _otpSheetOpen = false;
              });
            });
          }

          /// STATUS CHANGED FROM AT_LOCATION → IN_PROGRESS
          if (
          _lastBookingStatus == "at_location" &&
              currentStatus == "in_progress" &&
              !_serviceStartedToastShown
          ) {
            _serviceStartedToastShown = true;

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;

              /// Close OTP sheet if still open
              if (_otpSheetOpen && Navigator.canPop(context)) {
                Navigator.pop(context);
              }

              ScaffoldMessenger.of(context).hideCurrentSnackBar();

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    "OTP verified successfully. Service started.",
                  ),
                ),
              );
            });
          }

          /// RESET FOR FUTURE BOOKINGS
          if (currentStatus != "in_progress") {
            _serviceStartedToastShown = false;
          }

          _lastBookingStatus = currentStatus;

          /// RESET OTP AUTO OPEN FLAG
          if (
          currentStatus != "at_location" &&
              currentStatus != "in_progress"
          ) {
            _serviceOtpSheetShown = false;
          }

          if (
          data["status"] != "at_location" &&
              data["status"] != "in_progress"
          ) {
            _serviceOtpSheetShown = false;
          }

          final promoAsync = ref.watch(promoProvider(data['serviceId']));
          final localPromo = ref.watch(selectedPromoProvider(widget.bookingId));

          final selectedPromo = localPromo != null
              ? localPromo
              : data["appliedPromo"];
          List addons = data['addons'] ?? [];
          List categories = data['categories'] ?? [];
          final agentId = (data['agentId'] ?? '').toString().trim();

          final rawAgentSnapshot = data['agentSnapshot'];

          final Map<String, dynamic> agentData =
          rawAgentSnapshot is Map
              ? Map<String, dynamic>.from(rawAgentSnapshot)
              : <String, dynamic>{};

          // Payment calculations use the actual Firestore arrays.
          // Each category/add-on has a unit `price` and `quantity`.
          final itemBreakdown = _bookingPricingBreakdown(data);
          final double categorySubtotal = itemBreakdown['categorySubtotal']!;
          final double addonSubtotal = itemBreakdown['addonSubtotal']!;
          final double subtotal = itemBreakdown['subtotal']!;

          final double packageDiscount = toDouble(data["packageDiscount"]);
          final double packageDiscountPercentage =
          toDouble(data["packageDiscountPercentage"]);

          // Promo discount is calculated after the item subtotal is complete.
          final double promoBaseAmount =
          (subtotal - packageDiscount).clamp(0.0, double.infinity).toDouble();

          double discount = 0;
          if (selectedPromo != null) {
            final discountValue = toDouble(selectedPromo["discountValue"]);
            if (selectedPromo["discountType"] == "percentage") {
              discount = promoBaseAmount * (discountValue / 100);
              final maxDiscount = toDouble(selectedPromo["maxDiscount"]);
              if (maxDiscount > 0) {
                discount = discount.clamp(0.0, maxDiscount).toDouble();
              }
            } else {
              discount = discountValue;
            }
          }

          // Never allow discounts to make the taxable amount negative.
          discount = discount.clamp(
            0.0,
            (subtotal - packageDiscount).clamp(0.0, double.infinity),
          ).toDouble();

          final double subtotalAfterPackageDiscount =
          (subtotal - packageDiscount).clamp(0.0, double.infinity).toDouble();
          final double taxableBase =
          (subtotalAfterPackageDiscount - discount)
              .clamp(0.0, double.infinity)
              .toDouble();

          // Prefer the tax configuration captured when this booking was made.
          // This prevents later admin tax changes from altering old bookings.
          final Map<String, dynamic> savedTaxSettings =
          data['taxSettingsSnapshot'] is Map
              ? Map<String, dynamic>.from(data['taxSettingsSnapshot'])
              : <String, dynamic>{};
          final bool hasSavedTaxSnapshot = savedTaxSettings.isNotEmpty ||
              data.containsKey('gstPercentage') ||
              data.containsKey('taxEnabled');
          final Map<String, dynamic> effectiveTaxSettings = hasSavedTaxSnapshot
              ? savedTaxSettings
              : <String, dynamic>{
            'taxEnabled': data['taxEnabled'] ?? true,
            'gstPercent': data['gstPercentage'] ?? 18,
            'pricesIncludeTax': data['pricesIncludeTax'] ?? false,
          };
          final taxCalculation = TaxCalculator.calculate(
            amount: taxableBase,
            settings: effectiveTaxSettings,
          );
          final double taxableAmount = taxCalculation.taxableAmount;
          final double gst = taxCalculation.gstAmount;
          final double cgst = taxCalculation.cgstAmount;
          final double sgst = taxCalculation.sgstAmount;
          final double finalTotal = taxCalculation.totalAmount;

          // double baseFare = (data['totalAmount'] ?? 0).toDouble();
          // double gst = baseFare * 0.18;
          // double finalTotal = baseFare + gst;

          DateTime serviceDate =
              (data['serviceDate'] as Timestamp?)?.toDate() ?? DateTime.now();

          if (
          data["status"] == "completed" &&
              !_reminderBottomSheetShown
          ) {
            _reminderBottomSheetShown = true;

            WidgetsBinding.instance.addPostFrameCallback((_) async {
              final alreadyEnabled = await hasActiveReminder(data);

              if (!mounted) return;

              if (alreadyEnabled) {
                await FirebaseFirestore.instance
                    .collection("bookings")
                    .doc(widget.bookingId)
                    .update({
                  "reminderEnabled": true,
                  "reminderPopupShown": true,
                });

                return;
              }

              if (data["reminderPopupShown"] == true) {
                return;
              }

              await FirebaseFirestore.instance
                  .collection("bookings")
                  .doc(widget.bookingId)
                  .update({
                "reminderPopupShown": true,
              });

              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) =>
                    ServiceReminderBottomSheet(
                      serviceName: data["serviceName"],
                      onSave: (isEnabled, months) async {
                        await saveServiceReminder(
                          booking: data,
                          isEnabled: isEnabled,
                          months: months,
                        );
                      },
                    ),
              );
            });
          }
          // Normalize status values because older bookings/payment callbacks may
          // store different casing or successful-payment aliases.
          final String normalizedBookingStatus =
          (data['status'] ?? '').toString().trim().toLowerCase();
          final String normalizedPaymentStatus =
          (data['paymentStatus'] ?? '').toString().trim().toLowerCase();
          final bool isBookingCompleted =
              normalizedBookingStatus == 'completed';
          final bool isPaymentPaid = {
            'paid',
            'success',
            'successful',
            'completed',
            'captured',
            'succeeded',
          }.contains(normalizedPaymentStatus);

          final Set<String> assignedStatuses = {
            'assigned',
            'on_the_way',
            'at_location',
            'in_progress',
            'payment_pending',
            'completed',
          };

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      /// BOOKING SUMMARY CARD
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(.12),
                              blurRadius: 15,
                              offset: const Offset(0, 6),
                            )
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Stack(
                            children: [

                              /// 🔹 CONTENT
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [

                                    /// BOOKING ID ROW
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment
                                          .spaceBetween,
                                      children: [
                                        const Text(
                                          "Booking ID:",
                                          style: TextStyle(
                                            color: Colors.black87,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Text(
                                              (data['bookingId'] ??
                                                  widget.bookingId)
                                                  .toString()
                                                  .toUpperCase(),

                                              style: const TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            GestureDetector(
                                              onTap: () async {
                                                await Clipboard.setData(
                                                  ClipboardData(
                                                    text: (data['bookingId'] ??
                                                        widget.bookingId)
                                                        .toString(),
                                                  ),
                                                );
                                                ScaffoldMessenger
                                                    .of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                      content: Text(
                                                          "Booking ID copied")),
                                                );
                                              },
                                              child: const Icon(Icons.copy,
                                                  size: 16,
                                                  color: Colors.black),
                                            ),
                                          ],
                                        )
                                      ],
                                    ),

                                    const SizedBox(height: 14),
                                    const DashedLine(),
                                    const SizedBox(height: 14),

                                    /// 🔥 SERVICE + PACKAGE
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment
                                          .center,
                                      children: [

                                        /// SERVICE NAME
                                        Expanded(
                                          child: Text(
                                            data['serviceName'] ??
                                                "Service Name",
                                            style: const TextStyle(
                                              color: Colors.black,
                                              fontSize: 18,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),

                                        /// PACKAGE BADGE (DYNAMIC COLOR)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: _getColorFromHex(
                                                data['packageColor'] ??
                                                    "#000000"),
                                            borderRadius: BorderRadius.circular(
                                                20),
                                          ),
                                          child: Text(
                                            (data['packageName'] ?? "")
                                                .toString()
                                                .toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              letterSpacing: 1,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 10),

                                    Row(
                                      children: [

                                        /// DATE
                                        Text(
                                          DateFormat('dd MMM yyyy').format(
                                              serviceDate),
                                          style: const TextStyle(
                                            color: Colors.black87,
                                          ),
                                        ),

                                        const SizedBox(width: 6),

                                        const Text(
                                          "•",
                                          style: TextStyle(
                                              color: Colors.black54),
                                        ),

                                        const SizedBox(width: 6),

                                        /// TIME
                                        Text(
                                          data['timeSlot'],
                                          style: const TextStyle(
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      /// =========================================================
                      /// BOOKING STATUS CARD
                      /// =========================================================
                      ///
                      /// IMPORTANT:
                      /// This card depends ONLY on the booking document.
                      /// It must NOT disappear just because the agent document
                      /// is loading or cannot be read.

                      Builder(
                        builder: (context) {
                          return BookingStatusCard(
                            status: (data['status'] ?? 'pending').toString(),
                            otp: data['otp']?.toString() ?? '',
                            arrivalTime: serviceDate,
                            agentId: agentId,
                            agentData: agentData,
                            userLat: toDouble(data['address']?['lat']),
                            userLng: toDouble(data['address']?['lng']),
                            data: data,
                            bookingId: widget.bookingId,
                          );
                        },
                      ),

                      if (data["status"] == "at_location") ...[
                        const SizedBox(height: 22),

                        GestureDetector(
                          onTap: () {
                            _otpSheetOpen = true;

                            ServiceOtpBottomSheet.show(
                              context,
                              otp: data["otp"]?.toString() ?? "",
                            ).then((_) {
                              _otpSheetOpen = false;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(.05),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [

                                Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: Color(0xFF2D2D2D),
                                    size: 28,
                                  ),
                                ),

                                const SizedBox(width: 14),

                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment
                                        .start,
                                    children: [

                                      Text(
                                        "Service OTP",
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),

                                      SizedBox(height: 4),

                                      Text(
                                        "Share OTP with agent to start service",
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      if (data["status"] == "completed")
                        FutureBuilder<bool>(
                          future: reminderFuture,
                          builder: (context, snapshot) {
                            final reminderEnabled = snapshot.data ?? false;

                            if (reminderEnabled) {
                              return const SizedBox();
                            }

                            return Column(
                              children: [
                                const SizedBox(height: 22),

                                Container(
                                  padding: const EdgeInsets.all(18),

                                  decoration: BoxDecoration(
                                    color: Colors.white,

                                    borderRadius: BorderRadius.circular(24),

                                    border: Border.all(
                                      color: const Color(0xFFEDEDED),
                                    ),

                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(.03),
                                        blurRadius: 18,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),

                                  child: Row(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,

                                    children: [

                                      /// ICON
                                      Container(
                                        width: 56,
                                        height: 56,

                                        decoration: BoxDecoration(

                                          color: data["reminderEnabled"] == true
                                              ? const Color(0xFFF1FAF4)
                                              : const Color(0xFFFFF4E8),

                                          borderRadius:
                                          BorderRadius.circular(18),
                                        ),

                                        child: Icon(

                                          data["reminderEnabled"] == true
                                              ? Icons
                                              .notifications_active_rounded
                                              : Icons
                                              .notifications_none_rounded,

                                          color:
                                          data["reminderEnabled"] == true
                                              ? const Color(0xFF22C55E)
                                              : const Color(0xFFFF5E00),

                                          size: 28,
                                        ),
                                      ),

                                      const SizedBox(width: 16),

                                      /// TEXT SECTION
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,

                                          children: [

                                            /// TOP ROW
                                            Row(
                                              children: [

                                                Expanded(
                                                  child: Text(

                                                    data["reminderEnabled"] ==
                                                        true
                                                        ? "Reminder Enabled"
                                                        : "Service Reminder",

                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight
                                                          .w600,
                                                      color: Color(0xFF1A1A1A),
                                                    ),
                                                  ),
                                                ),

                                                /// STATUS CHIP
                                                Container(
                                                  padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 6,
                                                  ),

                                                  decoration: BoxDecoration(

                                                    color:
                                                    data["reminderEnabled"] ==
                                                        true
                                                        ? const Color(
                                                        0xFFF1FAF4)
                                                        : const Color(
                                                        0xFFFFF4E8),

                                                    borderRadius:
                                                    BorderRadius.circular(30),
                                                  ),

                                                  child: Text(

                                                    data["reminderEnabled"] ==
                                                        true
                                                        ? "Active"
                                                        : "Optional",

                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight
                                                          .w700,

                                                      color:
                                                      data["reminderEnabled"] ==
                                                          true
                                                          ? const Color(
                                                        0xFF22C55E,
                                                      )
                                                          : const Color(
                                                        0xFFFF5E00,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),

                                            const SizedBox(height: 8),

                                            /// DESCRIPTION
                                            Text(

                                              data["reminderEnabled"] == true

                                                  ? "We'll notify you when it's time to schedule your next cleaning service."

                                                  : "Enable smart reminders so you never miss your next cleaning.",

                                              style: const TextStyle(
                                                fontSize: 13,
                                                height: 1.5,
                                                color: Colors.grey,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),

                                            /// FOOTER
                                            if (data["reminderEnabled"] == true)
                                              Padding(
                                                padding:
                                                const EdgeInsets.only(top: 12),

                                                child: Row(
                                                  children: const [

                                                    Icon(
                                                      Icons
                                                          .check_circle_rounded,
                                                      size: 16,
                                                      color: Color(0xFF22C55E),
                                                    ),

                                                    SizedBox(width: 6),

                                                    Text(
                                                      "Reminder active",
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: Color(
                                                            0xFF22C55E),
                                                        fontWeight: FontWeight
                                                            .w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),

                                            /// BUTTON
                                            if (data["reminderEnabled"] != true)
                                              Padding(
                                                padding:
                                                const EdgeInsets.only(top: 16),

                                                child: SizedBox(
                                                  height: 44,

                                                  child: OutlinedButton.icon(

                                                    style:
                                                    OutlinedButton.styleFrom(

                                                      backgroundColor:
                                                      const Color(0xFFFFFFFF),

                                                      side: const BorderSide(
                                                        color: Color(
                                                            0xFFFF5E00),
                                                      ),

                                                      elevation: 0,

                                                      padding:
                                                      const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 18,
                                                      ),

                                                      shape:
                                                      RoundedRectangleBorder(
                                                        borderRadius:
                                                        BorderRadius.circular(
                                                          30,
                                                        ),
                                                      ),
                                                    ),

                                                    onPressed: () {
                                                      showModalBottomSheet(

                                                        context: context,

                                                        isScrollControlled: true,

                                                        backgroundColor:
                                                        Colors.transparent,

                                                        builder: (_) {
                                                          return ServiceReminderBottomSheet(

                                                            serviceName:
                                                            data["serviceName"],

                                                            onSave: (isEnabled,
                                                                months) async {
                                                              await saveServiceReminder(
                                                                booking: data,
                                                                isEnabled: isEnabled,
                                                                months: months,
                                                              );
                                                            },
                                                          );
                                                        },
                                                      );
                                                    },

                                                    icon: const Icon(
                                                      Icons
                                                          .notifications_active_rounded,
                                                      color: Color(0xFFFF5E00),
                                                      size: 18,
                                                    ),

                                                    label: const Text(
                                                      "Enable Reminder",
                                                      style: TextStyle(
                                                        color: Color(
                                                            0xFFFF5E00),
                                                        fontWeight: FontWeight
                                                            .w700,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),


                      /// =========================================================
                      /// AGENT CARD
                      /// =========================================================

                      if (assignedStatuses.contains(currentStatus) &&
                          agentId.isNotEmpty) ...[
                        const SizedBox(height: 22),

                        FutureBuilder<DocumentReference<Map<String, dynamic>>?>(
                          future: _resolveAgentReference(
                            [
                              agentId,
                              (data['agentDocumentId'] ?? '').toString(),
                              (data['documentId'] ?? '').toString(),
                              (agentData['documentId'] ?? '').toString(),
                              (agentData['agentId'] ?? '').toString(),
                            ],
                            phone: (data['agentPhone'] ?? agentData['phone'] ??
                                '')
                                .toString(),
                          ),
                          builder: (context, agentReferenceSnapshot) {
                            if (agentReferenceSnapshot.hasError) {
                              debugPrint(
                                'BookingDetails: agent reference error: ${agentReferenceSnapshot
                                    .error}',
                              );
                            }
                            if (agentReferenceSnapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(18),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final agentReference = agentReferenceSnapshot.data;
                            if (agentReference == null) {
                              debugPrint(
                                'BookingDetails: could not resolve agent reference for $agentId',
                              );
                            }

                            return StreamBuilder<DocumentSnapshot<
                                Map<String, dynamic>>>(
                              stream: agentReference?.snapshots(),
                              builder: (context, agentSnapshot) {
                                // Keep the booking snapshot as a fallback, but always
                                // prefer the live agents/{documentId} profile.
                                final Map<String, dynamic> liveAgent =
                                    agentSnapshot.data?.data() ??
                                        <String, dynamic>{};
                                final Map<String, dynamic> mergedAgent = {
                                  ...agentData,
                                  ...liveAgent,
                                };

                                // Firestore values may occasionally be stored as int,
                                // double, or numeric strings. Parse them safely.
                                double readDouble(dynamic value) {
                                  if (value is num) return value.toDouble();
                                  return double.tryParse(
                                      value?.toString() ?? '') ??
                                      0.0;
                                }

                                int readInt(dynamic value) {
                                  if (value is num) return value.toInt();
                                  return int.tryParse(
                                      value?.toString() ?? '') ?? 0;
                                }

                                final String agentName =
                                (mergedAgent['name'] ?? data['agentName'] ??
                                    'Agent')
                                    .toString();
                                final String agentPhone =
                                (mergedAgent['phone'] ?? data['agentPhone'] ??
                                    '')
                                    .toString();

                                String firstNonEmpty(List<dynamic> values) {
                                  for (final value in values) {
                                    final text = value?.toString().trim() ?? '';
                                    if (text.isNotEmpty) return text;
                                  }
                                  return '';
                                }

                                // Read the public/business ID from agent data only.
                                // Do not use agentReference.id (Firestore document ID).
                                final String publicAgentId = firstNonEmpty([
                                  mergedAgent['agentId'],
                                  mergedAgent['publicAgentId'],
                                  mergedAgent['publicId'],
                                  mergedAgent['agentCode'],
                                  agentData['agentId'],
                                  agentData['publicAgentId'],
                                  agentData['publicId'],
                                  agentData['agentCode'],
                                  data['agentPublicId'],
                                  data['publicAgentId'],
                                  data['agentCode'],
                                ]);

                                final String agentPhoto = firstNonEmpty([
                                  liveAgent['photo'],
                                  liveAgent['photoUrl'],
                                  liveAgent['profilePhoto'],
                                  agentData['photo'],
                                  agentData['photoUrl'],
                                  agentData['profilePhoto'],
                                  data['agentPhoto'],
                                ]);
                                final double liveRating = readDouble(
                                    liveAgent['rating']);
                                final double rating = liveRating > 0
                                    ? liveRating
                                    : readDouble(
                                    agentData['rating'] ?? data['agentRating']);
                                final int liveReviews = readInt(
                                    liveAgent['totalReviews']);
                                final int totalReviews = liveReviews > 0
                                    ? liveReviews
                                    : readInt(agentData['totalReviews'] ??
                                    data['agentTotalReviews']);
                                final int liveJobs = readInt(liveAgent['jobs']);
                                final int jobs = liveJobs > 0
                                    ? liveJobs
                                    : readInt(
                                    agentData['jobs'] ?? data['agentJobs']);
                                final String vehicleType =
                                (mergedAgent['vehicleType'] ?? '').toString();
                                final String vehicleNumber =
                                (mergedAgent['vehicleNumber'] ?? '').toString();

                                if (agentSnapshot.hasError) {
                                  debugPrint(
                                    'BookingDetails: failed to load agent $agentId: '
                                        '${agentSnapshot.error}',
                                  );
                                } else if (agentSnapshot.hasData &&
                                    !(agentSnapshot.data?.exists ?? false)) {
                                  debugPrint(
                                    'BookingDetails: agent document not found at '
                                        'agents/$agentId',
                                  );
                                }

                                return InkWell(
                                  onTap: () {
                                    AgentDetailsBottomSheet.show(
                                      context,
                                      publicAgentId: publicAgentId,
                                      agentDocumentId: agentReference?.id ?? '',
                                      name: agentName,
                                      phone: agentPhone,
                                      photo: agentPhoto,
                                      rating: rating,
                                      totalReviews: totalReviews,
                                      jobs: jobs,
                                      vehicleType: vehicleType,
                                      vehicleNumber: vehicleNumber,

                                      // Preserve your current call visibility condition.
                                      showCallButton: currentStatus !=
                                          'completed',

                                      onCall: () {
                                        // Connect your existing call functionality here.
                                      },

                                      onMessage: () {
                                        // Connect your existing chat screen here.
                                      },
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 10,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        // Agent photo
                                        CircleAvatar(
                                          radius: 28,
                                          backgroundColor: Colors.grey.shade100,
                                          backgroundImage: agentPhoto.isNotEmpty
                                              ? CachedNetworkImageProvider(
                                              agentPhoto)
                                              : null,
                                          child: agentPhoto.isEmpty
                                              ? const Icon(
                                            Icons.person,
                                            color: Colors.grey,
                                            size: 28,
                                          )
                                              : null,
                                        ),

                                        const SizedBox(width: 12),

                                        // Agent name and rating
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment
                                                .start,
                                            children: [
                                              Text(
                                                agentName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),

                                              const SizedBox(height: 5),

                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.star_rounded,
                                                    color: Color(0xFFFFA000),
                                                    size: 16,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    rating.toStringAsFixed(1),
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.black87,
                                                      fontWeight: FontWeight
                                                          .w600,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    '($totalReviews ${totalReviews ==
                                                        1
                                                        ? 'Review'
                                                        : 'Reviews'})',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.black54,
                                                      fontWeight: FontWeight
                                                          .w500,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    width: 3,
                                                    height: 3,
                                                    decoration: const BoxDecoration(
                                                      color: Colors.black38,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    '$jobs Jobs Done',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.black54,
                                                      fontWeight: FontWeight
                                                          .w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),

                                        const SizedBox(width: 8),

                                        // Expand details
                                        const Icon(
                                          Icons.arrow_forward_ios,
                                          size: 16,
                                          color: Colors.grey,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],

                      StreamBuilder<QuerySnapshot>(
                        stream: reviewAsync,
                        builder: (context, snapshot) {
                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const SizedBox();
                          }

                          final doc = snapshot.data!.docs.first;
                          final review = doc.data() as Map<String, dynamic>;
                          final reviewId = doc.id;

                          return Container(
                            margin: const EdgeInsets.only(top: 20),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                )
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                /// TITLE
                                Row(
                                  mainAxisAlignment: MainAxisAlignment
                                      .spaceBetween,
                                  children: [
                                    const Text(
                                      "Your Review & Ratings",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),

                                    /// ✏️ EDIT ICON
                                    GestureDetector(
                                      onTap: () {
                                        ReviewBottomSheet.show(
                                          context,
                                          bookingId: widget.bookingId,
                                          bookingData: data,
                                          agentId: agentId,
                                          existingReview: review,
                                          reviewId: reviewId,
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                              color: Colors.grey.shade300),
                                          borderRadius: BorderRadius.circular(
                                              10),
                                        ),
                                        child: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 12),
                                const DashedLine(),
                                const SizedBox(height: 12),

                                /// ⭐ RATING
                                Row(
                                  children: [

                                    /// ⭐ RATING
                                    Row(
                                      children: List.generate(5, (index) {
                                        return Icon(
                                          index < (review['rating'] ?? 0)
                                              ? Icons.star
                                              : Icons.star_border,
                                          color: Colors.orange,
                                          size: 18,
                                        );
                                      }),
                                    ),

                                    const SizedBox(width: 6),

                                    /// DOT
                                    const Text(
                                      "•",
                                      style: TextStyle(color: Colors.black45),
                                    ),

                                    const SizedBox(width: 6),

                                    /// TIME AGO
                                    Text(
                                      _timeAgo(
                                        (review['updatedAt'] ??
                                            review['createdAt']) as Timestamp?,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black45,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 10),

                                /// 📝 REVIEW TEXT
                                if ((review['review'] ?? "")
                                    .toString()
                                    .isNotEmpty)
                                  Text(
                                    review['review'],
                                    style: const TextStyle(
                                      color: Colors.black87,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 22),

                      _modernCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            const Text(
                              "Service schedule & location",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                            ),

                            const SizedBox(height: 16),

                            _detailRow(
                              icon: Icons.local_car_wash,
                              // label: "Service",
                              value: data['serviceName'] ?? "",
                            ),

                            const Divider(height: 26),

                            _detailRow(
                              icon: Icons.calendar_today,
                              // label: "Service Date",
                              value: DateFormat('dd MMM yyyy').format(
                                  serviceDate),
                            ),

                            const Divider(height: 26),

                            _detailRow(
                              icon: Icons.access_time,
                              // label: "Time Slot",
                              value: data['timeSlot'] ?? "",
                            ),

                            const Divider(height: 26),

                            _detailRow(
                              icon: Icons.location_on,
                              // label: "Address",
                              value: _formatAddress(data['address']),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      /// SELECTED SERVICE DETAILS
                      _modernCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Match the heading style used by Service schedule & location.
                            const Text(
                              "Service details",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF1F2937),
                              ),
                            ),

                            const SizedBox(height: 16),

                            /// SELECTED CATEGORIES / SERVICE ITEMS
                            if ((data['categories'] ?? []).isNotEmpty) ...[
                              _bookingSectionLabel(
                                getCategoryTitle(data['serviceId']),
                                icon: Icons.home_repair_service_outlined,
                              ),
                              const SizedBox(height: 10),
                              ...((data['categories'] as List).map((cat) {
                                final int qty = _bookingItemQuantity(cat);
                                final String itemName =
                                (cat['name'] ?? 'Service item').toString();
                                return _bookingIncludedItem(
                                  title: itemName,
                                  trailing: 'Qty $qty',
                                );
                              })),
                            ] else
                              ...[
                                _bookingSectionLabel(
                                  'Selected service',
                                  icon: Icons.home_repair_service_outlined,
                                ),
                                const SizedBox(height: 10),
                                _bookingIncludedItem(
                                  title: (data['packageName'] ??
                                      data['serviceName'] ??
                                      'Service package').toString(),
                                  trailing: 'Included',
                                ),
                              ],

                            /// ADD-ON ITEMS
                            if ((data['addons'] ?? []).isNotEmpty) ...[
                              const SizedBox(height: 16),
                              const Divider(
                                  height: 1, color: Color(0xFFE5E7EB)),
                              const SizedBox(height: 16),
                              _bookingSectionLabel(
                                'Add-ons',
                                icon: Icons.add_circle_outline_rounded,
                                helper: 'Additional options you selected',
                              ),
                              const SizedBox(height: 10),
                              ...((data['addons'] as List).map((addon) {
                                final int qty = _bookingItemQuantity(addon);
                                return _bookingIncludedItem(
                                  title: (addon['name'] ?? 'Add-on').toString(),
                                  trailing: 'Qty $qty',
                                  isAddon: true,
                                );
                              })),
                            ],

                            /// SPECIAL INSTRUCTIONS
                            if (hasInstructions || canEditInstructions) ...[
                              const SizedBox(height: 16),
                              const Divider(
                                  height: 1, color: Color(0xFFE5E7EB)),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _bookingSectionLabel(
                                      'Special instructions',
                                      icon: Icons.notes_rounded,
                                      helper: 'Notes for your service professional',
                                    ),
                                  ),
                                  if (canEditInstructions)
                                    TextButton.icon(
                                      onPressed: () {
                                        _showEditInstructionDialog(
                                          context,
                                          widget.bookingId,
                                          data['instructions'] ?? '',
                                        );
                                      },
                                      icon: const Icon(
                                          Icons.edit_outlined, size: 16),
                                      label: Text(
                                          hasInstructions ? 'Edit' : 'Add'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: const Color(
                                            0xFFFF5E00),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: const Color(0xFFE5E7EB)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 17,
                                      color: hasInstructions
                                          ? const Color(0xFF6B7280)
                                          : const Color(0xFF9CA3AF),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        hasInstructions
                                            ? data['instructions'].toString()
                                            : 'No special instructions added. You can add a note if there is anything the professional should know.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.5,
                                          color: hasInstructions
                                              ? const Color(0xFF374151)
                                              : const Color(0xFF9CA3AF),
                                          fontStyle: hasInstructions
                                              ? FontStyle.normal
                                              : FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      if (["pending",
                        "searching_agent",
                        "assigned",
                        "cancelled",
                      ].contains(data['status'])) ...[
                        const SizedBox(height: 22),
                        _modernCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [

                              const Text(
                                "Reschedule & Cancel",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),

                              const SizedBox(height: 16),

                              /// 🔁 RESCHEDULE
                              _actionTile(
                                icon: Icons.schedule,
                                title: "Re-Schedule Booking",
                                color: Colors.black,
                                onTap: () {
                                  _showRescheduleSheet(context, ref, data);
                                },
                              ),

                              if (data["status"] != "cancelled") ...[
                                const SizedBox(height: 10),

                                _actionTile(
                                  icon: Icons.cancel,
                                  title: "Cancel Booking",
                                  color: Colors.black,
                                  onTap: () {
                                    _showCancelBottomSheet(
                                      context,
                                      widget.bookingId,
                                      (data['serviceDate'] as Timestamp)
                                          .toDate(),
                                      (data['timeSlot'] ?? '').toString(),
                                      data['bookingDate'] as Timestamp?,
                                      data['status'] ?? '',
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      if (((data['paymentStatus'] == "pending" &&
                          data['status'] != "completed" &&
                          data['status'] != "cancelled") ||
                          data['paymentStatus'] == "failed"))
                        promoAsync.when(
                          loading: () => const SizedBox(),
                          error: (_, __) => const SizedBox(),
                          data: (promos) {
                            if (promos.isEmpty) return const SizedBox();

                            final currentApplied =
                                ref.watch(
                                    selectedPromoProvider(widget.bookingId)) ??
                                    data["appliedPromo"] as Map<String,
                                        dynamic>?;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 22),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment
                                      .spaceBetween,
                                  children: [
                                    const Text(
                                      "Offers for you",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF1F2937),
                                      ),
                                    ),
                                    Text(
                                      "${promos.length} available",
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF6B7280),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 82,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: promos.length,
                                    separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                    itemBuilder: (context, index) {
                                      final promo = promos[index];
                                      final code =
                                      (promo["code"] ?? "").toString();
                                      final isApplied =
                                          currentApplied?["code"] == code;
                                      final expiry = promo["expiryDate"];
                                      final isExpired = expiry is Timestamp &&
                                          expiry.toDate().isBefore(
                                              DateTime.now());
                                      final discountType =
                                      (promo["discountType"] ?? "percentage")
                                          .toString();
                                      final discountValue =
                                      toDouble(promo["discountValue"]);
                                      final discountText = discountType ==
                                          "percentage"
                                          ? "${discountValue.toStringAsFixed(
                                          0)}% OFF"
                                          : "₹${discountValue.toStringAsFixed(
                                          0)} OFF";

                                      void showOfferDetails() {
                                        showPromoDetailsBottomSheet(
                                          context: context,
                                          promo: promo,
                                          mode: PromoDetailsMode.booking,
                                          isApplied: isApplied,
                                          isExpired: isExpired,
                                          onBookingAction: (sheetContext,
                                              remove) async {
                                            final error = await applyPromoToBooking(
                                              bookingId: widget.bookingId,
                                              promo: remove ? null : promo,
                                            );

                                            if (error != null) {
                                              if (sheetContext.mounted) {
                                                ScaffoldMessenger.of(context)
                                                  ..hideCurrentSnackBar()
                                                  ..showSnackBar(
                                                    SnackBar(
                                                        content: Text(error)),
                                                  );
                                              }
                                              return;
                                            }

                                            ref
                                                .read(selectedPromoProvider(
                                              widget.bookingId,
                                            ).notifier)
                                                .state = remove ? null : promo;

                                            if (sheetContext.mounted) {
                                              Navigator.pop(sheetContext);
                                            }

                                            if (mounted) {
                                              ScaffoldMessenger.of(context)
                                                ..hideCurrentSnackBar()
                                                ..showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      remove
                                                          ? 'Promo code removed'
                                                          : '$code applied successfully',
                                                    ),
                                                  ),
                                                );
                                            }
                                          },
                                        );
                                      }

                                      final offerTitle =
                                      (promo["title"] ?? "").toString().trim();
                                      final cardTitle = offerTitle.isNotEmpty
                                          ? offerTitle
                                          : "Get $discountText";
                                      final cardDescription =
                                      (promo["shortDescription"] ??
                                          promo["description"] ??
                                          "")
                                          .toString()
                                          .trim();

                                      // Soft premium pastel backgrounds with coordinated
                                      // accent colors (lavender, mint, and powder blue).
                                      final palette = <Map<String, Color>>[
                                        {
                                          "background": const Color(0xFFF1ECFA),
                                          "accent": const Color(0xFF7556A8),
                                          "text": const Color(0xFF35264D),
                                        },
                                        {
                                          "background": const Color(0xFFEAF5EF),
                                          "accent": const Color(0xFF398565),
                                          "text": const Color(0xFF244B3A),
                                        },
                                        {
                                          "background": const Color(0xFFEAF2FB),
                                          "accent": const Color(0xFF4779B8),
                                          "text": const Color(0xFF263F5E),
                                        },
                                        {
                                          "background": const Color(0xFFF8F0E8),
                                          "accent": const Color(0xFFB47A43),
                                          "text": const Color(0xFF65462B),
                                        },
                                      ];
                                      final cardPalette =
                                      palette[index % palette.length];
                                      final cardBackground = cardPalette["background"]!;
                                      final cardAccent = cardPalette["accent"]!;
                                      final cardText = cardPalette["text"]!;

                                      return InkWell(
                                        onTap: showOfferDetails,
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          width: MediaQuery
                                              .of(context)
                                              .size
                                              .width * 0.83,
                                          height: 64,
                                          padding: const EdgeInsets.fromLTRB(
                                              12, 8, 0, 8),
                                          decoration: BoxDecoration(
                                            color: cardBackground,
                                            borderRadius: BorderRadius.circular(
                                                12),
                                            border: Border.all(
                                              color: cardAccent.withOpacity(
                                                  0.16),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 32,
                                                height: 32,
                                                decoration: BoxDecoration(
                                                  color: cardAccent.withOpacity(
                                                      0.12),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Icons.percent_rounded,
                                                  color: cardAccent,
                                                  size: 19,
                                                ),
                                              ),
                                              const SizedBox(width: 9),
                                              Expanded(
                                                child: Column(
                                                  mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                                  crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      cardTitle,
                                                      maxLines: 1,
                                                      overflow: TextOverflow
                                                          .ellipsis,
                                                      style: TextStyle(
                                                        color: cardText,
                                                        fontSize: 14,
                                                        fontWeight: FontWeight
                                                            .w700,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      cardDescription.isNotEmpty
                                                          ? cardDescription
                                                          : "$discountText on your booking",
                                                      maxLines: 2,
                                                      overflow: TextOverflow
                                                          .ellipsis,
                                                      style: TextStyle(
                                                        color: cardText
                                                            .withOpacity(
                                                            0.78),
                                                        fontSize: 11,
                                                        height: 1.15,
                                                        fontWeight: FontWeight
                                                            .w500,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 7),
                                              Container(
                                                width: 1,
                                                height: 48,
                                                color: cardAccent.withOpacity(
                                                    0.22),
                                              ),
                                              SizedBox(
                                                width: 62,
                                                child: Column(
                                                  mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      isApplied
                                                          ? Icons
                                                          .check_circle_outline_rounded
                                                          : isExpired
                                                          ? Icons
                                                          .timer_off_outlined
                                                          : Icons
                                                          .arrow_forward_rounded,
                                                      color: cardAccent,
                                                      size: 19,
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      isApplied
                                                          ? "Applied!"
                                                          : isExpired
                                                          ? "Expired"
                                                          : "View",
                                                      textAlign: TextAlign
                                                          .center,
                                                      style: TextStyle(
                                                        color: cardAccent,
                                                        fontSize: 10,
                                                        fontWeight: FontWeight
                                                            .w700,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                      const SizedBox(height: 22),

                      /// PAYMENT SUMMARY
                      _modernCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [

                                /// LEFT: TITLE
                                const Text(
                                  "Payment Summary",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),

                                /// RIGHT: STATUS BADGE
                                Row(
                                  children: [
                                    Icon(
                                      data['paymentStatus'] == "paid"
                                          ? Icons.check_circle
                                          : Icons.pending,
                                      size: 14,
                                      color: data['paymentStatus'] == "paid"
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      data['paymentStatus'] == "paid"
                                          ? "Completed"
                                          : "Payment Pending",
                                      style: TextStyle(
                                        color: data['paymentStatus'] == "paid"
                                            ? Colors.green
                                            : Colors.red,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            /// CATEGORY ITEMS
                            ...categories.map((cat) {
                              int qty = _bookingItemQuantity(cat);
                              double price = toDouble(cat['price']);

                              return _priceItem(cat['name'], qty, price);
                            }),

                            /// ADDON ITEMS
                            ...addons.map((addon) {
                              int qty = _bookingItemQuantity(addon);
                              double price = toDouble(addon['price']);

                              return _priceItem(addon['name'], qty, price);
                            }),

                            const SizedBox(height: 10),
                            const DashedLine(),
                            const SizedBox(height: 10),

                            /// SUBTOTAL
                            _paymentRow("Subtotal", subtotal),

                            const SizedBox(height: 6),

                            if (packageDiscount > 0) ...[
                              _paymentRow(
                                "Package Discount (${packageDiscountPercentage
                                    .toStringAsFixed(0)}%)",
                                -packageDiscount,
                                textColor: Colors.green,
                              ),
                              _paymentRow(
                                "Subtotal After Package Discount",
                                subtotalAfterPackageDiscount,
                              ),
                            ],

                            if (discount > 0)
                              _paymentRow(
                                "Promotion (${selectedPromo?["code"] ??
                                    data["promoCode"] ?? ""})",
                                -discount,
                                textColor: Colors.green,
                              ),

                            if (packageDiscount > 0 || discount > 0)
                              _paymentRow(
                                "Taxable Amount",
                                taxableAmount,
                              ),

                            if (taxCalculation.taxEnabled && gst > 0) ...[
                              if (taxCalculation.igstAmount > 0)
                                _paymentRow("IGST (${taxCalculation.gstPercent
                                    .toStringAsFixed(0)}%)",
                                    taxCalculation.igstAmount)
                              else
                                ...[
                                  _paymentRow(
                                      "CGST (${(taxCalculation.gstPercent / 2)
                                          .toStringAsFixed(1)}%)", cgst),
                                  _paymentRow(
                                      "SGST (${(taxCalculation.gstPercent / 2)
                                          .toStringAsFixed(1)}%)", sgst),
                                ],
                            ],

                            const SizedBox(height: 10),
                            const Divider(),

                            /// TOTAL
                            _paymentRow(
                              "Total Payable",
                              finalTotal,
                              isBold: true,
                            ),
                          ],
                        ),
                      ),

                      ...[
                        const SizedBox(height: 22),
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection("bookings")
                              .doc(widget.bookingId)
                              .collection("transactions")
                              .orderBy("createdAt", descending: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const SizedBox.shrink();
                            }

                            final allTransactions = snapshot.data!.docs;
                            final successfulTransactions = allTransactions
                                .where((doc) {
                              final tx = doc.data() as Map<String, dynamic>;
                              final status = (tx["status"] ?? "")
                                  .toString()
                                  .toLowerCase();
                              return status == "success" ||
                                  status == "completed";
                            }).toList();

                            final failedCount = allTransactions.where((doc) {
                              final tx = doc.data() as Map<String, dynamic>;
                              final status = (tx["status"] ?? "")
                                  .toString()
                                  .toLowerCase();
                              return status == "failed" || status == "failure";
                            }).length;

                            if (successfulTransactions.isEmpty &&
                                failedCount == 0) {
                              return const SizedBox.shrink();
                            }

                            return _modernCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Payment History",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (successfulTransactions.isNotEmpty) ...[
                                    const SizedBox(height: 14),
                                    ...List.generate(
                                        successfulTransactions.length, (index) {
                                      final doc = successfulTransactions[index];
                                      final tx = doc.data() as Map<
                                          String,
                                          dynamic>;
                                      final isLast = index ==
                                          successfulTransactions.length - 1;

                                      return Container(
                                        padding: EdgeInsets.only(
                                          top: 4,
                                          bottom: isLast ? 0 : 18,
                                        ),
                                        margin: EdgeInsets.only(
                                          bottom: isLast ? 0 : 18,
                                        ),
                                        decoration: BoxDecoration(
                                          border: isLast
                                              ? null
                                              : Border(
                                            bottom: BorderSide(
                                              color: Colors.grey.shade400,
                                              width: 1,
                                            ),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment
                                              .start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  width: 42,
                                                  height: 42,
                                                  decoration: BoxDecoration(
                                                    color: Colors.green
                                                        .withOpacity(.12),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.check_circle,
                                                    color: Colors.green,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                    children: [
                                                      const Text(
                                                        "Payment Successful",
                                                        style: TextStyle(
                                                          fontWeight: FontWeight
                                                              .w600,
                                                          fontSize: 15,
                                                          color: Colors.green,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        tx["createdAt"] != null
                                                            ? DateFormat(
                                                          'dd MMM yyyy, hh:mm a',
                                                        ).format(
                                                          (tx["createdAt"] as Timestamp)
                                                              .toDate(),
                                                        )
                                                            : "-",
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.grey
                                                              .shade600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Text(
                                                  "₹${(tx["amount"] ?? 0)
                                                      .toStringAsFixed(2)}",
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 14),
                                            const DashedLine(),
                                            const SizedBox(height: 14),
                                            _paymentHistoryRow(
                                              "Payment Method",
                                              tx["paymentMethod"] ?? "N/A",
                                            ),
                                            _paymentHistoryRow(
                                              "Payment ID",
                                              tx["paymentId"] ?? "N/A",
                                            ),
                                            _paymentHistoryRow(
                                              "Order ID",
                                              tx["orderId"] ?? "N/A",
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                  if (failedCount > 0) ...[
                                    if (successfulTransactions
                                        .isNotEmpty) const SizedBox(height: 16),
                                    Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFFAF8),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: const Color(0xFFFED7CC)),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                                alpha: 0.02),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                              16),
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    TransactionHistoryPage(
                                                      bookingId: widget
                                                          .bookingId,
                                                    ),
                                              ),
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 12),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 32,
                                                  height: 32,
                                                  decoration: const BoxDecoration(
                                                    color: Color(0xFFEF4444),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(
                                                    Icons.priority_high_rounded,
                                                    color: Colors.white,
                                                    size: 17,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment
                                                        .start,
                                                    children: [
                                                      Text(
                                                        "$failedCount failed transaction${failedCount ==
                                                            1 ? '' : 's'}",
                                                        style: const TextStyle(
                                                          color: Color(
                                                              0xFF1F242D),
                                                          fontSize: 13.5,
                                                          fontWeight: FontWeight
                                                              .w500,
                                                          letterSpacing: -0.15,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      const Text(
                                                        "View transaction history",
                                                        style: TextStyle(
                                                          color: Color(
                                                              0xFFFF6B00),
                                                          fontSize: 12.5,
                                                          fontWeight: FontWeight
                                                              .w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                const Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 20,
                                                  color: Color(0xFF9CA3AF),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // Sticky payment action: white information area + orange button.
              if ((data['paymentStatus'] == "pending" ||
                  data['paymentStatus'] == "failed") &&
                  data['status'] == "payment_pending")
                SafeArea(
                  top: false,
                  child: _stickyBookingActionBar(
                    context: context,
                    title: "TOTAL PAYABLE",
                    amount: finalTotal,
                    totalSavings: packageDiscount + discount,
                    promoSavings: discount,
                    buttonLabel: "Pay Now",
                    buttonIcon: Icons.arrow_forward_rounded,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PaymentPage(
                                bookingId: widget.bookingId,
                                amount: finalTotal,
                                cgst: cgst,
                                sgst: sgst,
                                subtotal: subtotal,
                                taxEnabled: taxCalculation.taxEnabled,
                                cgstPercent: taxCalculation.gstPercent / 2,
                                sgstPercent: taxCalculation.gstPercent / 2,
                                igst: taxCalculation.igstAmount,
                                gstPercent: taxCalculation.gstPercent,
                                packageDiscount: packageDiscount,
                                promoDiscount: discount,
                              ),
                        ),
                      );
                    },
                  ),
                ),

              // Keep invoice download visible for every completed booking.
              // Payment status is normalized separately so values such as
              // success/successful/captured are also recognized as paid.
              if (isBookingCompleted)
                SafeArea(
                  top: false,
                  child: _stickyBookingActionBar(
                    context: context,
                    title: isPaymentPaid
                        ? "PAYMENT STATUS: PAID"
                        : "PAYMENT STATUS: ${normalizedPaymentStatus.isEmpty
                        ? 'PENDING'
                        : normalizedPaymentStatus.toUpperCase()}",
                    amount: finalTotal,
                    totalSavings: packageDiscount + discount,
                    promoSavings: discount,
                    buttonLabel: "Download Invoice",
                    buttonIcon: Icons.download_rounded,
                    onPressed: () async {
                      await InvoiceService.generateInvoice(
                        bookingDocId: widget.bookingId,
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
      // floating support button here
    );
  }


  Widget _stickyBookingActionBar({
    required BuildContext context,
    required String title,
    required double amount,
    required String buttonLabel,
    required IconData buttonIcon,
    required VoidCallback onPressed,
    double totalSavings = 0,
    double promoSavings = 0,
  }) {
    final savings = totalSavings.clamp(0.0, double.infinity).toDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Compact savings strip sits directly above the sticky footer action.
        if (savings > 0)
          Container(
            width: double.infinity,
            // margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFDDF5E8),
              // borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.savings_outlined,
                  size: 15,
                  color: Color(0xFF287A4B),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: "₹${savings.toStringAsFixed(0)} saved! ",
                          style: const TextStyle(
                            color: Color(0xFF287A4B),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        TextSpan(
                          text: promoSavings > 0
                              ? "on this order, including ₹${promoSavings
                              .toStringAsFixed(0)} with your promo."
                              : "on this order with package discount.",
                          style: const TextStyle(
                            color: Color(0xFF397A55),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 16, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey.shade200)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.55,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "₹${amount.toStringAsFixed(2)}",
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: onPressed,
                  icon: Icon(buttonIcon, size: 18),
                  label: Text(
                    buttonLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5500),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openServiceOtpSheet(Map<String, dynamic> data) {
    final rawAgent = data['agentSnapshot'];
    final agentMap = rawAgent is Map
        ? Map<String, dynamic>.from(rawAgent)
        : <String, dynamic>{};

    final name = (agentMap['name'] ?? data['agentName'] ?? '').toString();
    final photo = (agentMap['photo'] ??
        agentMap['photoUrl'] ??
        agentMap['profilePhoto'] ??
        data['agentPhoto'] ??
        '')
        .toString();
    final vehicleType =
    (agentMap['vehicleType'] ?? data['vehicleType'] ?? '').toString();
    final vehicleNumber =
    (agentMap['vehicleNumber'] ?? data['vehicleNumber'] ?? '').toString();

    final rawRating = agentMap['rating'] ?? data['agentRating'];
    final rating = rawRating is num
        ? rawRating.toDouble()
        : double.tryParse(rawRating?.toString() ?? '') ?? 0.0;

    final rawReviews = agentMap['totalReviews'] ?? data['agentTotalReviews'];
    final totalReviews = rawReviews is num
        ? rawReviews.toInt()
        : int.tryParse(rawReviews?.toString() ?? '') ?? 0;

    _otpSheetOpen = true;
    ServiceOtpBottomSheet.show(
      context,
      otp: data["otp"]?.toString() ?? "",
      agentName: name,
      agentPhoto: photo,
      vehicleType: vehicleType,
      vehicleNumber: vehicleNumber,
      rating: rating,
      totalReviews: totalReviews,
      serviceName: data["serviceName"]?.toString(),
    ).then((_) {
      _otpSheetOpen = false;
    });
  }

  /// ================= CANCEL BOTTOM SHEET =================
  void _showCancelBottomSheet(BuildContext context,
      String bookingId,
      DateTime serviceDate,
      String timeSlot,
      Timestamp? bookingDate,
      String status,) {
    CancelBookingBottomSheet.show(
      context: context,
      bookingId: bookingId,
      serviceDate: serviceDate,
      bookingDate: bookingDate,
      timeSlot: timeSlot,
      status: status,
      onCancel: _cancelBooking,
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey.shade50,
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: color,
              ),
            ),
            const Spacer(),
            const Icon(Icons.arrow_forward_ios, size: 14),
          ],
        ),
      ),
    );
  }

  Widget promoBanner({
    required BuildContext context,
    required String bookingId,
    required String text,
    required Map<String, dynamic> promo,
    required Map<String, dynamic>? appliedPromo,
    required WidgetRef ref,
  }) {
    final selectedPromo =
        ref.watch(selectedPromoProvider(widget.bookingId))
            ?? appliedPromo;

    final isApplied = selectedPromo != null &&
        selectedPromo["code"] == promo["code"];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F3FF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
              Icons.local_offer, color: const Color(0xFF1565C0), size: 18),
          const SizedBox(width: 8),

          /// TEXT
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: const Color(0xFF1565C0),
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),

          /// APPLY BUTTON
          GestureDetector(
            onTap: () async {
              if (isApplied) {

                /// REMOVE PROMO
                ref
                    .read(selectedPromoProvider(widget.bookingId).notifier)
                    .state = null;

                final error = await applyPromoToBooking(
                  bookingId: widget.bookingId,
                  promo: null,
                );

                if (error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error)),
                  );

                  return;
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Promotional code removed"),
                  ),
                );
              } else {

                /// APPLY NEW PROMO
                final error = await applyPromoToBooking(
                  bookingId: widget.bookingId,
                  promo: promo,
                );

                if (error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error)),
                  );

                  return;
                }

                ref
                    .read(selectedPromoProvider(widget.bookingId).notifier)
                    .state = promo;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      "${promo["code"]} applied successfully",
                    ),
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  isApplied ? "Remove" : "Apply",
                  key: ValueKey(isApplied),
                  style: TextStyle(
                    color: isApplied ? Colors.green : Colors.black,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget serviceStatusBanner(String status) {
    String text;
    IconData icon;
    Color color;

    switch (status) {
      case "assigned":
        text = "Agent Assigned";
        icon = Icons.person;
        color = Colors.blue;
        break;

      case "on_the_way":
        text = "Agent on the way";
        icon = Icons.person;
        color = Colors.blue;
        break;

      case "at_location":
        text = "Agent arrived";
        icon = Icons.person;
        color = Colors.blue;
        break;

      case "in_progress":
        text = "Service In Progress";
        icon = Icons.cleaning_services;
        color = const Color(0xFFFF5E00);
        break;

      case "payment_pending":
        text = "Payment Pending";
        icon = Icons.payment;
        color = Colors.deepOrange;
        break;

      case "completed":
        text = "Service Completed";
        icon = Icons.check_circle;
        color = Colors.green;
        break;

      default:
        text = "Waiting for Agent";
        icon = Icons.access_time;
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(.2)),
      ),
      child: Row(
        children: [

          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: color,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow({
    required IconData icon,
    // required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            // color: const Color(0xFFFF5E00).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: Colors.black87,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Text(
              //   label,
              //   style: const TextStyle(
              //     fontSize: 13,
              //     color: Colors.grey,
              //     fontWeight: FontWeight.w500,
              //   ),
              // ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _serviceChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.only(right: 8, bottom: 8),
      decoration: BoxDecoration(
        // color: const Color(0xFFFF5E00).withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFF5E00),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Color(0xFFFF5E00),
        ),
      ),
    );
  }

  Widget _priceItem(String title, int qty, double price) {
    double total = qty * price;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              "$title x$qty",
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
          ),
          Text(
            "₹${total.toStringAsFixed(0)}",
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentRow(String title,
      double amount, {
        bool isBold = false,
        Color? textColor,
      }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight:
            isBold ? FontWeight.w500 : FontWeight.w400,
            color: textColor ??
                (isBold ? Colors.black : Colors.black54),
          ),
        ),
        Text(
          "${amount < 0 ? "- " : ""}₹ ${amount.abs().toStringAsFixed(2)}",
          style: TextStyle(
            fontSize: 15,
            fontWeight:
            isBold ? FontWeight.w500 : FontWeight.w400,
            color: textColor,
          ),
        ),
      ],
    );
  }

  Widget _categoryRow(String title, int qty, double price) {
    double total = qty * price;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [

          Expanded(
            child: Text(
              "$title  x$qty",
              style: const TextStyle(
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
          ),

          Text(
            "₹ ${total.toStringAsFixed(0)}",
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _formatAddress(dynamic addressData) {
    if (addressData == null) return "";

    if (addressData is Map<String, dynamic>) {
      return [
        addressData["houseNo"],
        addressData["area"],
        addressData["city"],
        addressData["state"],
        addressData["pincode"],
      ].where((e) =>
      e != null && e
          .toString()
          .isNotEmpty).join(", ");
    }

    return addressData.toString();
  }

  Widget _offerDetailBullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(
              Icons.circle,
              size: 6,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookingSectionLabel(String title, {
    required IconData icon,
    String? helper,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: const Color(0xFF6B7280)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF374151),
                ),
              ),
              if (helper != null) ...[
                const SizedBox(height: 3),
                Text(
                  helper,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _bookingIncludedItem({
    required String title,
    required String trailing,
    bool isAddon = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Container(
            width: 27,
            height: 27,
            decoration: BoxDecoration(
              color: isAddon
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFFFF7ED),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isAddon ? Icons.add_rounded : Icons.check_rounded,
              size: 16,
              color: isAddon
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFFF5E00),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.black87,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              trailing,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modernCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: child,
    );
  }

  Widget _infoRow(String title, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _paymentHistoryRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [

          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRescheduleSheet(BuildContext context, WidgetRef ref,
      Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          BookingBottomSheet(
            serviceId: data['serviceId'],
            serviceName: data['serviceName'],
            packageData: {
              "id": data['packageId'],
              "name": data['packageName'],
            },
            selectedAddons: {},
            selectedCategories: {},
            categoryPrices: {},
            addonsData: {},
            appliedPromo: ref.read(selectedPromoProvider(widget.bookingId)),

            /// ✅ FIXED
            bookingId: widget.bookingId,
            existingBooking: data,
          ),
    );
  }
}

/// ==================== UPDATE PROMO-CODE STATUS IN BOOKING =====================
Future<String?> applyPromoToBooking({
  required String bookingId,
  required Map<String, dynamic>? promo,
}) async {
  try {
    final firestore = FirebaseFirestore.instance;
    final bookingRef = firestore.collection("bookings").doc(bookingId);
    final snapshot = await bookingRef.get();

    if (!snapshot.exists) return "Booking not found";

    final data = snapshot.data()!;
    final oldPromo = data["appliedPromo"] is Map
        ? Map<String, dynamic>.from(data["appliedPromo"] as Map)
        : null;
    final oldCode = (oldPromo?["code"] ?? data["promoCode"] ?? "").toString();

    if (promo != null &&
        oldCode.isNotEmpty &&
        oldCode.toLowerCase() ==
            (promo["code"] ?? "").toString().toLowerCase()) {
      return null;
    }

    final breakdown = _bookingPricingBreakdown(data);
    final categorySubtotal = breakdown["categorySubtotal"]!;
    final addonSubtotal = breakdown["addonSubtotal"]!;
    final subtotal = breakdown["subtotal"]!;
    final packageDiscount = toDouble(data["packageDiscount"]);
    final promoBaseAmount =
    (subtotal - packageDiscount).clamp(0.0, double.infinity).toDouble();

    // Validate the replacement promo BEFORE changing usage counts or removing
    // the currently applied promo. Invalid codes must not alter the booking.
    DocumentReference<Map<String, dynamic>>? newPromoRef;
    Map<String, dynamic>? promoData;
    double discount = 0;

    if (promo != null) {
      final code = (promo["code"] ?? "").toString().trim();
      if (code.isEmpty) return "Invalid promo code";

      final promoQuery = await firestore
          .collection("promoCodes")
          .where("code", isEqualTo: code)
          .limit(1)
          .get();

      if (promoQuery.docs.isEmpty) return "Invalid promo code";

      final promoDoc = promoQuery.docs.first;
      promoData = promoDoc.data();
      newPromoRef = promoDoc.reference;

      if (promoData["isActive"] != true) return "Promo inactive";

      final expiryValue = promoData["expiryDate"];
      if (expiryValue is Timestamp &&
          DateTime.now().isAfter(expiryValue.toDate())) {
        return "Promo expired";
      }

      final minOrder = toDouble(promoData["minOrderValue"]);
      if (subtotal < minOrder) {
        return "Minimum order ₹${minOrder.toInt()} required";
      }

      final services = promoData["applicableServices"] is List
          ? promoData["applicableServices"] as List
          : <dynamic>[];

      String normalize(String value) =>
          value
              .toLowerCase()
              .replaceAll(" ", "")
              .replaceAll("_", "")
              .replaceAll("&", "")
              .trim();

      final serviceId = (data["serviceId"] ?? "").toString();
      final validService = services.any(
            (service) => normalize(service.toString()) == normalize(serviceId),
      );
      if (!validService) return "Promo not valid for this service";

      final usedCount = toDouble(promoData["usedCount"]).toInt();
      final usageLimit = toDouble(promoData["usageLimit"]).toInt();
      // When replacing a promo with itself, its current usage is freed first.
      final sameOldCode = oldCode.isNotEmpty &&
          oldCode.toLowerCase() == code.toLowerCase();
      if (usageLimit > 0 &&
          usedCount - (sameOldCode ? 1 : 0) >= usageLimit) {
        return "Promo fully used";
      }

      final userBookings = await firestore
          .collection("bookings")
          .where("userId", isEqualTo: data["userId"])
          .where("promoCode", isEqualTo: code)
          .get();

      final alreadyUsedByUser = userBookings.docs
          .where((doc) => doc.id != bookingId)
          .length;
      final perUserLimit = toDouble(promoData["perUserLimit"]).toInt();
      if (alreadyUsedByUser >= (perUserLimit > 0 ? perUserLimit : 1)) {
        return "User limit reached";
      }

      if (promoData["firstBookingOnly"] == true) {
        final bookings = await firestore
            .collection("bookings")
            .where("userId", isEqualTo: data["userId"])
            .get();
        final previousBookings =
        bookings.docs.where((doc) => doc.id != bookingId);
        if (previousBookings.isNotEmpty) {
          return "Promo valid only for your first booking";
        }
      }

      final discountValue = toDouble(promoData["discountValue"]);
      if (promoData["discountType"] == "percentage") {
        discount = promoBaseAmount * (discountValue / 100);
        final maxDiscount = toDouble(promoData["maxDiscount"]);
        if (maxDiscount > 0) {
          discount = discount.clamp(0.0, maxDiscount).toDouble();
        }
      } else {
        discount = discountValue;
      }

      discount = discount.clamp(0.0, promoBaseAmount).toDouble();
    }

    final taxableAmount =
    (subtotal - packageDiscount - discount)
        .clamp(0.0, double.infinity)
        .toDouble();
    final gst = taxableAmount * 0.18;
    final finalAmount = taxableAmount + gst;

    // Update usage counters only after all validation has passed.
    final batch = firestore.batch();

    if (oldCode.isNotEmpty) {
      final oldPromoQuery = await firestore
          .collection("promoCodes")
          .where("code", isEqualTo: oldCode)
          .limit(1)
          .get();

      if (oldPromoQuery.docs.isNotEmpty) {
        batch.update(oldPromoQuery.docs.first.reference, {
          "usedCount": FieldValue.increment(-1),
        });
      }
    }

    if (promo != null && newPromoRef != null) {
      batch.update(newPromoRef, {
        "usedCount": FieldValue.increment(1),
      });
    }

    // Dot-path updates preserve any other existing keys inside `pricing`.
    final bookingUpdate = <String, dynamic>{
      "pricing.categorySubtotal": categorySubtotal,
      "pricing.addonSubtotal": addonSubtotal,
      "pricing.subtotal": subtotal,
      "pricing.packageDiscount": packageDiscount,
      "pricing.packageDiscountPercentage": toDouble(
          data["packageDiscountPercentage"]),
      "pricing.subtotalAfterPackageDiscount": (subtotal - packageDiscount)
          .clamp(0.0, double.infinity)
          .toDouble(),
      "pricing.promoCode": promoData?["code"] ?? promo?["code"] ??
          FieldValue.delete(),
      "pricing.promoDiscount": discount,
      "pricing.gstPercentage": 18,
      "pricing.discount": discount,
      "pricing.taxableAmount": taxableAmount,
      "pricing.gst": gst,
      "pricing.cgst": gst / 2,
      "pricing.sgst": gst / 2,
      "pricing.finalAmount": finalAmount,
      "pricing.totalAmount": finalAmount,
      "subtotal": subtotal,
      "discount": discount,
      "gst": gst,
      "cgst": gst / 2,
      "sgst": gst / 2,
      "finalAmount": finalAmount,
      "updatedAt": FieldValue.serverTimestamp(),
    };

    if (promo == null) {
      bookingUpdate.addAll({
        "appliedPromo": FieldValue.delete(),
        "promoCode": FieldValue.delete(),
        "promoAppliedAt": FieldValue.delete(),
      });
    } else {
      bookingUpdate.addAll({
        "appliedPromo": {
          "code": promoData?["code"] ?? promo["code"],
          "title": promoData?["title"] ?? promo["title"],
          "discountType": promoData?["discountType"] ?? promo["discountType"],
          "discountValue":
          promoData?["discountValue"] ?? promo["discountValue"],
          "maxDiscount": promoData?["maxDiscount"] ?? promo["maxDiscount"] ?? 0,
        },
        "promoCode": promoData?["code"] ?? promo["code"],
        "promoAppliedAt": FieldValue.serverTimestamp(),
      });
    }

    batch.update(bookingRef, bookingUpdate);
    await batch.commit();

    return null;
  } catch (e, stackTrace) {
    debugPrint("PROMO APPLY ERROR: $e");
    debugPrintStack(stackTrace: stackTrace);
    return e.toString();
  }
}

/// ================= CANCEL BOOKING =================
Future<void> _cancelBooking(BuildContext context,
    String bookingId,
    DateTime serviceDate,
    String timeSlot,
    Timestamp? bookingDate,
    String status,
    String reason,) async {
  final result = await CancellationService.instance.cancelBooking(
    bookingId: bookingId,
    serviceDate: serviceDate,
    timeSlot: timeSlot,
    reason: reason,
  );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(result.message)));
}


class BookingStepper extends StatelessWidget {
  final String status;

  const BookingStepper({super.key, required this.status});

  final List<Map<String, dynamic>> steps = const [
    {"key": "pending", "label": "PENDING", "icon": Icons.access_time},
    {"key": "assigned", "label": "ASSIGNED", "icon": Icons.people},
    {"key": "in_progress", "label": "IN PROGRESS", "icon": Icons.settings},
    {"key": "payment_pending", "label": "PAYMENT", "icon": Icons.payment},
    {"key": "completed", "label": "COMPLETED", "icon": Icons.flag},
  ];

  @override
  Widget build(BuildContext context) {
    int currentIndex = steps.indexWhere((s) => s["key"] == status);
    if (currentIndex == -1) currentIndex = 0;

    return Row(
      children: List.generate(steps.length, (index) {
        bool isPast = index < currentIndex;
        bool isCurrent = index == currentIndex;
        bool isFuture = index > currentIndex;

        return Expanded(
          child: Column(
            children: [
              Row(
                children: [

                  /// STEP CIRCLE
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut,
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isCurrent
                          ? const LinearGradient(
                        colors: [
                          Color(0xFFFF5E00),
                          Color(0xFFFF5E00),
                        ],
                      )
                          : null,
                      color: isPast
                          ? Colors.grey.shade600
                          : isFuture
                          ? Colors.grey.shade300
                          : null,
                      boxShadow: isCurrent
                          ? [
                        BoxShadow(
                          color: const Color(0xFFFF5E00).withOpacity(.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        )
                      ]
                          : [],
                    ),
                    child: Icon(
                      isPast ? Icons.check : steps[index]["icon"],
                      color: Colors.white,
                      size: 22,
                    ),
                  ),

                  /// CONNECTOR
                  if (index != steps.length - 1)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        height: 3,
                        margin:
                        const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: index < currentIndex
                              ? Colors.grey.shade600
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 6),

              /// LABEL
              Text(
                steps[index]["label"],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: isFuture
                      ? Colors.grey
                      : Colors.black,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

Color _getColorFromHex(String hex) {
  final buffer = StringBuffer();
  if (hex.length == 6 || hex.length == 7) buffer.write('ff');
  buffer.write(hex.replaceFirst('#', ''));
  return Color(int.parse(buffer.toString(), radix: 16));
}

/// DASHED LINE
class DashedLine extends StatelessWidget {
  const DashedLine({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: List.generate(
            (constraints.maxWidth / 8).floor(),
                (index) =>
                Container(
                  width: 4,
                  height: 1,
                  color: Colors.grey.shade400,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                ),
          ),
        );
      },
    );
  }
}