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
import '../widgets/review_bottom_sheet.dart';
import '../widgets/cancel_booking_bottom_sheet.dart';
import 'booking_bottom_sheet.dart';
import 'payment_page.dart';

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

final agentProvider =
StreamProvider.family<DocumentSnapshot<Map<String, dynamic>>?, String>(
      (ref, agentId) {
    if (agentId.isEmpty) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('agents')
        .doc(agentId)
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

      String normalize(String value) {
        return value
            .toLowerCase()
            .replaceAll(" ", "")
            .replaceAll("_", "")
            .trim();
      }

      List<Map<String, dynamic>> promos = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();

        final services = data["applicableServices"];

        if (services is List) {
          bool matched = services.any(
                (s) =>
            normalize(s.toString()) ==
                normalize(serviceId.toString()),
          );

          if (matched) {
            promos.add({
              "id": doc.id,
              "code": data["code"],
              "title": data["title"] ?? "",
              "description": data["description"] ?? "",
              "discountValue": data["discountValue"] ?? 0,
              "discountType": data["discountType"] ?? "percentage",
              "maxDiscount": data["maxDiscount"],
              "expiryDate": data["expiryDate"],
            });
          }
        }
      }

      return promos;
    });

double toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is int) return value.toDouble();
  if (value is double) return value;
  return double.tryParse(value.toString()) ?? 0.0;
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
    final controller = TextEditingController(text: currentInstruction);

    await showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Edit Instructions",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 15, color: Colors.black87),
                  decoration: InputDecoration(
                    hintText: "E.g., Please call before arrival or park outside",
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    filled: true,
                    fillColor: const Color(0xFFF8F9FA),
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                          color: Color(0xFFFF8A00), width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF8A00), Color(0xFFFF5E00)],
                          ),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          onPressed: () async {
                            await FirebaseFirestore.instance
                                .collection("bookings")
                                .doc(bookingId)
                                .update({
                              "instructions": controller.text.trim(),
                              "updatedAt": FieldValue.serverTimestamp(),
                            });

                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Instructions updated"),
                                ),
                              );
                            }
                          },
                          child: const Text(
                            "Save",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
        title: const Text("Bookings Details",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
        backgroundColor: const Color(0xFFF2F2F2),
        elevation: 0,
        centerTitle: true,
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

          final canEditInstructions = [
            "pending",
            "searching_agent",
            "assigned",
            "on_the_way",
          ].contains(data["status"]);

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
          final agentId = data['agentId'] ?? "";
          final agentAsync = agentId.isNotEmpty ? ref.watch(
              agentProvider(agentId)) : null;

          // 🔢 Payment Calculations
          double subtotal = 0;

          /// Categories
          for (var cat in categories) {
            int qty = cat['qty'] ?? 1;
            double price = toDouble(cat['price']);
            subtotal += qty * price;
          }

          /// Addons
          for (var addon in addons) {
            int qty = addon['qty'] ?? 1;
            double price = toDouble(addon['price']);
            subtotal += qty * price;
          }

          double packageDiscount =
          toDouble(data["packageDiscount"]);

          double packageDiscountPercentage =
          toDouble(data["packageDiscountPercentage"]);

          /// Discount
          double discount = 0;

          double promoBaseAmount =
              subtotal - packageDiscount;

          if (selectedPromo != null) {
            if (selectedPromo["discountType"] == "percentage") {
              discount =
                  promoBaseAmount *
                      ((selectedPromo["discountValue"] ?? 0) / 100);

              double maxDiscount =
              toDouble(selectedPromo["maxDiscount"]);

              if (maxDiscount > 0) {
                discount = discount.clamp(0, maxDiscount);
              }
            } else {
              discount =
                  toDouble(selectedPromo["discountValue"]);
            }
          }

          /// GST (18%) → on (subtotal - discount)
          double taxableAmount =
              subtotal -
                  packageDiscount -
                  discount;
          double gst = taxableAmount * 0.18;

          /// ✅ FINAL TOTAL (correct)
          double finalTotal = taxableAmount + gst;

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
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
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
                                        (data['bookingId'] ?? widget.bookingId)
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
                                            size: 16, color: Colors.black),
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
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [

                                  /// SERVICE NAME
                                  Expanded(
                                    child: Text(
                                      data['serviceName'] ?? "Service Name",
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),

                                  /// PACKAGE BADGE (DYNAMIC COLOR)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _getColorFromHex(
                                          data['packageColor'] ?? "#000000"),
                                      borderRadius: BorderRadius.circular(20),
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
                                    style: TextStyle(color: Colors.black54),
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

                if (agentAsync != null)
                  agentAsync.when(
                    loading: () => const SizedBox(),
                    error: (e, _) => const SizedBox(),
                    data: (agentDoc) {
                      final agent = agentDoc?.data();

                      return BookingStatusCard(
                        status: data['status'],
                        otp: data['otp']?.toString() ?? "",
                        arrivalTime: serviceDate,
                        agentData: agent,
                        agentId: data['agentId'] ?? "",
                        userLat: toDouble(data['address']?['lat']),
                        userLng: toDouble(data['address']?['lng']),
                        data: data,
                        bookingId: widget.bookingId,
                        topWidget: Image.network(
                          "https://img.freepik.com/premium-photo/man-washing-black-car-with-water-spray_1410957-17854.jpg",
                          fit: BoxFit.cover,
                        ),
                      );
                    },
                  )
                else
                  BookingStatusCard(
                    status: data['status'],
                    otp: data['otp']?.toString() ?? "",
                    arrivalTime: serviceDate,
                    agentId: data['agentId'] ?? "",
                    userLat: toDouble(data['address']?['lat']),
                    userLng: toDouble(data['address']?['lng']),
                    data: data,
                    bookingId: widget.bookingId,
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                Text(
                                  "Service OTP",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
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
                                        ? Icons.notifications_active_rounded
                                        : Icons.notifications_none_rounded,

                                    color:
                                    data["reminderEnabled"] == true
                                        ? const Color(0xFF22C55E)
                                        : const Color(0xFFFF8A00),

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

                                              data["reminderEnabled"] == true
                                                  ? "Reminder Enabled"
                                                  : "Service Reminder",

                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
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
                                              data["reminderEnabled"] == true
                                                  ? const Color(0xFFF1FAF4)
                                                  : const Color(0xFFFFF4E8),

                                              borderRadius:
                                              BorderRadius.circular(30),
                                            ),

                                            child: Text(

                                              data["reminderEnabled"] == true
                                                  ? "Active"
                                                  : "Optional",

                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,

                                                color:
                                                data["reminderEnabled"] ==
                                                    true
                                                    ? const Color(
                                                  0xFF22C55E,
                                                )
                                                    : const Color(
                                                  0xFFFF8A00,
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
                                                Icons.check_circle_rounded,
                                                size: 16,
                                                color: Color(0xFF22C55E),
                                              ),

                                              SizedBox(width: 6),

                                              Text(
                                                "Reminder active",
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Color(0xFF22C55E),
                                                  fontWeight: FontWeight.w600,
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
                                                  color: Color(0xFFFF8A00),
                                                ),

                                                elevation: 0,

                                                padding:
                                                const EdgeInsets.symmetric(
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
                                                color: Color(0xFFFF8A00),
                                                size: 18,
                                              ),

                                              label: const Text(
                                                "Enable Reminder",
                                                style: TextStyle(
                                                  color: Color(0xFFFF8A00),
                                                  fontWeight: FontWeight.w700,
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

                /// AGENT CARD
                if ([
                  "assigned",
                  "on_the_way",
                  "at_location",
                  "in_progress",
                  "payment",
                  "completed"
                ]
                    .contains(data['status']) && agentAsync != null) ...[
                  const SizedBox(height: 22),
                  agentAsync.when(
                    loading: () => const SizedBox(),
                    error: (e, _) => const SizedBox(),
                    data: (agentDoc) {
                      final agent = agentDoc?.data();
                      if (agent == null) return const SizedBox();

                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            )
                          ],
                        ),
                        child: Row(
                          children: [

                            /// PROFILE IMAGE
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: Colors.grey.shade200,
                              backgroundImage: (agent['photo'] != null &&
                                  agent['photo']
                                      .toString()
                                      .isNotEmpty)
                                  ? NetworkImage(agent['photo'])
                                  : null,
                              child: (agent['photo'] == null ||
                                  agent['photo']
                                      .toString()
                                      .isEmpty)
                                  ? const Icon(Icons.person, color: Colors.grey)
                                  : null,
                            ),

                            const SizedBox(width: 12),

                            /// NAME + RATING
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [

                                  /// NAME
                                  Text(
                                    agent['name'] ?? "",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),

                                  /// RATING + JOB COUNT
                                  Row(
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.star, size: 16,
                                              color: Colors.orange),
                                          const SizedBox(width: 4),
                                          Text(
                                            (agent['rating'] ?? 0).toString(),
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            "(${agent['totalReviews'] ?? 0})",
                                            style: const TextStyle(
                                                color: Colors.grey),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(width: 8),

                                      const Text("•",
                                          style: TextStyle(
                                              color: Colors.black54)),

                                      const SizedBox(width: 8),

                                      const Icon(Icons.work_outline,
                                          size: 16, color: Colors.black54),

                                      const SizedBox(width: 4),

                                      Text(
                                        (agent['jobs'] ?? 0).toString(),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            if(data["status"] != "completed")

                            /// CALL BUTTON
                              Container(
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.call_outlined,
                                    color: Colors.black87,
                                    size: 18,
                                  ),
                                  onPressed: () {},
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                ),
                              ),

                            /// CHAT BUTTON
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.chat_bubble_outline,
                                  color: Colors.black87,
                                  size: 18,
                                ),
                                onPressed: () {},
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],

                StreamBuilder<QuerySnapshot>(
                  stream: reviewAsync,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Your Review & Ratings",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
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
                                    borderRadius: BorderRadius.circular(10),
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
                          fontWeight: FontWeight.w600,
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
                        value: DateFormat('dd MMM yyyy').format(serviceDate),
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

                /// BOOKING DETAILS
                _modernCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Booking details",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// ----------------------
                      /// CATEGORIES
                      /// ----------------------
                      if ((data['categories'] ?? []).isNotEmpty) ...[
                        Text(
                          getCategoryTitle(data['serviceId']),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Wrap(
                          children: (data['categories'] as List).map((cat) {
                            int qty = cat['qty'] ?? 1;

                            return _serviceChip(
                              "${cat['name']} x$qty",
                            );
                          }).toList(),
                        ),
                      ],

                      /// ----------------------
                      /// ADDONS
                      /// ----------------------
                      if ((data['addons'] ?? []).isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const DashedLine(),
                        const SizedBox(height: 10),

                        const Text(
                          "Add-ons",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Wrap(
                          children: (data['addons'] as List).map((addon) {
                            int qty = addon['qty'] ?? 1;

                            return _serviceChip(
                              "${addon['name']} x$qty",
                            );
                          }).toList(),
                        ),
                      ],

                      if (hasInstructions || canEditInstructions) ...[
                        const SizedBox(height: 10),
                        const DashedLine(),
                        const SizedBox(height: 10),

                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                "Special Instructions",
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),

                            if (canEditInstructions)
                              InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () {
                                  _showEditInstructionDialog(
                                    context,
                                    widget.bookingId,
                                    data["instructions"] ?? "",
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF8A00).withOpacity(
                                        0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.edit_outlined,
                                        size: 14,
                                        color: Color(0xFFFF8A00),
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        hasInstructions ? "Edit" : "Add",
                                        style: const TextStyle(
                                          color: Color(0xFFFF8A00),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade300,
                            ),
                          ),
                          child: Text(
                            hasInstructions
                                ? data['instructions']
                                : "No special instructions added yet.",
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: hasInstructions
                                  ? Colors.black87
                                  : Colors.grey,
                              fontStyle: hasInstructions
                                  ? FontStyle.normal
                                  : FontStyle.italic,
                            ),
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
                            fontWeight: FontWeight.w600,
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
                                (data['serviceDate'] as Timestamp).toDate(),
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

                const SizedBox(height: 22),

                if (data['paymentStatus'] == "pending" &&
                    data['status'] != "completed" &&
                    data['status'] != "cancelled" ||
                    data['paymentStatus'] == "failed")
                  promoAsync.when(
                    loading: () => const SizedBox(),
                    error: (_, __) => const SizedBox(),
                    data: (promos) {
                      if (promos.isEmpty) {
                        return const SizedBox();
                      }

                      return Column(
                        children: promos.map((promo) {
                          final appliedPromo =
                          data["appliedPromo"] as Map<String, dynamic>?;

                          final bool isApplied =
                              appliedPromo?["code"] == promo["code"];

                          final bool isExpired =
                              promo["expiryDate"] != null &&
                                  (promo["expiryDate"] as Timestamp)
                                      .toDate()
                                      .isBefore(DateTime.now());

                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),

                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),

                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),

                            child: Stack(
                              children: [

                                /// TOP GREY STRIP
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 10,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF424242),
                                      borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(20),
                                        bottomRight: Radius.circular(20),
                                      ),
                                    ),

                                    child: RichText(
                                      text: TextSpan(
                                        children: [
                                          const TextSpan(
                                            text: "Get ",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          TextSpan(
                                            text:
                                            "${promo["discountValue"]}% OFF",
                                            style: const TextStyle(
                                              color: Color(0xFFFF8A00),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const TextSpan(
                                            text: " with ",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          TextSpan(
                                            text: promo["code"] ?? "",
                                            style: const TextStyle(
                                              color: Color(0xFFFF8A00),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    52,
                                    16,
                                    16,
                                  ),
                                  child: Row(
                                    children: [

                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [

                                            Text(
                                              promo["title"] ??
                                                  "Special Offer",
                                              style: TextStyle(
                                                color: Colors.black87,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),

                                            const SizedBox(height: 4),

                                            Builder(
                                              builder: (context) {
                                                final Timestamp? expiryTs =
                                                promo["expiryDate"] as Timestamp?;

                                                /// NO EXPIRY DATE
                                                if (expiryTs == null) {
                                                  return Column(
                                                    crossAxisAlignment: CrossAxisAlignment
                                                        .start,
                                                    children: [
                                                      Text(
                                                        promo["description"] ??
                                                            "Apply promo code and save more",
                                                        style: TextStyle(
                                                          color: Colors.grey
                                                              .shade500,
                                                          fontSize: 12,
                                                          height: 1.4,
                                                        ),
                                                      ),

                                                      const SizedBox(height: 4),

                                                      const Row(
                                                        children: [
                                                          Icon(
                                                            Icons
                                                                .local_offer_outlined,
                                                            size: 14,
                                                            color: Color(
                                                                0xFFFF8A00),
                                                          ),

                                                          SizedBox(width: 4),

                                                          Text(
                                                            "Limited time offer",
                                                            style: TextStyle(
                                                              color: Color(
                                                                  0xFFFF8A00),
                                                              fontSize: 12,
                                                              fontWeight: FontWeight
                                                                  .w600,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  );
                                                }

                                                final expiryDate = expiryTs
                                                    .toDate();
                                                final difference = expiryDate
                                                    .difference(DateTime.now());

                                                /// EXPIRED
                                                if (difference.isNegative) {
                                                  return Column(
                                                    crossAxisAlignment: CrossAxisAlignment
                                                        .start,
                                                    children: [
                                                      const Row(
                                                        children: [
                                                          Icon(
                                                            Icons.error_outline,
                                                            size: 14,
                                                            color: Colors.red,
                                                          ),

                                                          SizedBox(width: 4),

                                                          Text(
                                                            "Promo code expired.",
                                                            style: TextStyle(
                                                              color: Colors.red,
                                                              fontSize: 12,
                                                              fontWeight: FontWeight
                                                                  .w600,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  );
                                                }

                                                final days = difference.inDays;
                                                final hours = difference
                                                    .inHours % 24;
                                                final minutes = difference
                                                    .inMinutes % 60;

                                                /// ACTIVE PROMO
                                                return Column(
                                                  crossAxisAlignment: CrossAxisAlignment
                                                      .start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        const Icon(
                                                          Icons.schedule,
                                                          size: 14,
                                                          color: Color(
                                                              0xFFFF8A00),
                                                        ),

                                                        const SizedBox(
                                                            width: 4),

                                                        Text(
                                                          "Expires in $days d $hours h $minutes m",
                                                          style: const TextStyle(
                                                            color: Color(
                                                                0xFFFF8A00),
                                                            fontSize: 12,
                                                            fontWeight: FontWeight
                                                                .w600,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),

                                      const SizedBox(width: 12),

                                      /// APPLY BUTTON
                                      GestureDetector(
                                        onTap: isExpired
                                            ? () {
                                          ScaffoldMessenger
                                              .of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Promo code expired. Please check again later.",
                                              ),
                                            ),
                                          );
                                        }
                                            : () async {
                                          if (isApplied) {
                                            final error = await applyPromoToBooking(
                                              bookingId: widget.bookingId,
                                              promo: null,
                                            );

                                            if (error != null) {
                                              ScaffoldMessenger.of(
                                                  context).showSnackBar(
                                                SnackBar(
                                                    content: Text(error)),
                                              );
                                              return;
                                            }

                                            ref
                                                .read(
                                                selectedPromoProvider(
                                                    widget.bookingId)
                                                    .notifier)
                                                .state = null;

                                            ScaffoldMessenger
                                                .of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    "Promotional code removed"),
                                              ),
                                            );
                                          } else {
                                            final error = await applyPromoToBooking(
                                              bookingId: widget.bookingId,
                                              promo: promo,
                                            );

                                            if (error != null) {
                                              ScaffoldMessenger.of(
                                                  context).showSnackBar(
                                                SnackBar(
                                                    content: Text(error)),
                                              );
                                              return;
                                            }

                                            ref
                                                .read(
                                                selectedPromoProvider(
                                                    widget.bookingId)
                                                    .notifier)
                                                .state = promo;

                                            ScaffoldMessenger
                                                .of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  "${promo["code"]} applied successfully",
                                                ),
                                              ),
                                            );
                                          }
                                        },

                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 6,
                                          ),

                                          decoration: BoxDecoration(
                                            gradient: isApplied
                                                ? const LinearGradient(
                                              colors: [
                                                Color(0xFF22C55E),
                                                Color(0xFF16A34A),
                                              ],
                                            )
                                                : const LinearGradient(
                                              colors: [
                                                Color(0xFFFF8A00),
                                                Color(0xFFFF5E00),
                                              ],
                                            ),
                                            borderRadius:
                                            BorderRadius.circular(30),
                                          ),

                                          child: Text(
                                            isExpired
                                                ? "Expired"
                                                : isApplied
                                                ? "Remove"
                                                : "Apply",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),

                const SizedBox(height: 4),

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
                              fontWeight: FontWeight.w600,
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
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      /// CATEGORY ITEMS
                      ...categories.map((cat) {
                        int qty = cat['qty'] ?? 1;
                        double price = toDouble(cat['price']);

                        return _priceItem(cat['name'], qty, price);
                      }),

                      /// ADDON ITEMS
                      ...addons.map((addon) {
                        int qty = addon['qty'] ?? 1;
                        double price = toDouble(addon['price']);

                        return _priceItem(addon['name'], qty, price);
                      }),

                      const SizedBox(height: 10),
                      const DashedLine(),
                      const SizedBox(height: 10),

                      /// SUBTOTAL
                      _paymentRow("Subtotal", subtotal),

                      const SizedBox(height: 6),

                      if (packageDiscount > 0)
                        _paymentRow(
                          "Package Discount (${packageDiscountPercentage
                              .toStringAsFixed(0)}%)",
                          -packageDiscount,
                          textColor: Colors.green,
                        ),

                      if (discount > 0)
                        _paymentRow(
                          "Promo (${selectedPromo?["code"] ??
                              data["promoCode"]})",
                          -discount,
                          textColor: Colors.green,
                        ),

                      if (
                      packageDiscount > 0 ||
                          discount > 0
                      )
                        _paymentRow(
                          "Taxable Amount",
                          taxableAmount,
                        ),

                      _paymentRow("GST (18%)", gst),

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

                if (data['paymentStatus'] != "pending") ...[
                  const SizedBox(height: 22),

                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("bookings")
                        .doc(widget.bookingId)
                        .collection("transactions")
                        .orderBy("createdAt", descending: true)
                        .snapshots(),

                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const SizedBox();
                      }

                      final transactions = snapshot.data!.docs;

                      return _modernCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            /// TITLE
                            const Text(
                              "Payment History",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(height: 14),

                            /// TRANSACTION LIST
                            ...List.generate(transactions.length, (index) {
                              final doc = transactions[index];
                              final tx = doc.data() as Map<String, dynamic>;

                              final bool isSuccess = tx["status"] == "success";
                              final bool isLast = index ==
                                  transactions.length - 1;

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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [

                                    /// TOP ROW
                                    Row(
                                      children: [

                                        /// STATUS ICON
                                        Container(
                                          width: 42,
                                          height: 42,

                                          decoration: BoxDecoration(
                                            color: isSuccess
                                                ? Colors.green.withOpacity(.12)
                                                : Colors.red.withOpacity(.12),

                                            shape: BoxShape.circle,
                                          ),

                                          child: Icon(
                                            isSuccess
                                                ? Icons.check_circle
                                                : Icons.close,

                                            color: isSuccess
                                                ? Colors.green
                                                : Colors.red,
                                          ),
                                        ),

                                        const SizedBox(width: 12),

                                        /// STATUS TEXT
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment.start,

                                            children: [

                                              Text(
                                                isSuccess
                                                    ? "Payment Successful"
                                                    : "Payment Failed",

                                                style: TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 15,

                                                  color: isSuccess
                                                      ? Colors.green
                                                      : Colors.red,
                                                ),
                                              ),

                                              const SizedBox(height: 4),

                                              Text(
                                                tx["createdAt"] != null
                                                    ? DateFormat(
                                                  'dd MMM yyyy, hh:mm a',
                                                ).format(
                                                  (tx["createdAt"]
                                                  as Timestamp)
                                                      .toDate(),
                                                )
                                                    : "-",

                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        /// AMOUNT
                                        Text(
                                          "₹${(tx["amount"] ?? 0)
                                              .toStringAsFixed(2)}",

                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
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

                                    if (isSuccess) ...[
                                      _paymentHistoryRow(
                                        "Payment ID",
                                        tx["paymentId"] ?? "N/A",
                                      ),

                                      _paymentHistoryRow(
                                        "Order ID",
                                        tx["orderId"] ?? "N/A",
                                      ),
                                    ],

                                    if (!isSuccess) ...[
                                      _paymentHistoryRow(
                                        "Error",
                                        tx["errorReason"] ?? "Failed",
                                      ),

                                      _paymentHistoryRow(
                                        "Message",
                                        tx["errorMessage"] ?? "-",
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }).toList(),

                            const SizedBox(height: 8),

                            if (data['paymentStatus'] != "failed") ...[

                              /// DOWNLOAD BUTTON
                              SizedBox(
                                width: double.infinity,
                                height: 44,

                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await InvoiceService.generateInvoice(
                                      bookingDocId: widget.bookingId,
                                    );
                                  },

                                  icon: const Icon(
                                    Icons.download,
                                    size: 18,
                                    color: Color(0xFFFF8A00),
                                  ),

                                  label: const Text(
                                    "Download Invoice",
                                    style: TextStyle(
                                      color: Color(0xFFFF8A00),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),

                                  style: OutlinedButton.styleFrom(

                                    foregroundColor: const Color(0xFFFF8A00),

                                    side: const BorderSide(
                                      color: Color(0xFFFF8A00),
                                      width: 1.3,
                                    ),

                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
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

                /// PAY NOW
                if (
                (data['paymentStatus'] == "pending" ||
                    data['paymentStatus'] == "failed") &&
                    data['status'] == "payment"
                )...[
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PaymentPage(
                                  bookingId: widget.bookingId,
                                  amount: finalTotal,
                                  cgst: gst / 2,
                                  sgst: gst / 2,
                                  subtotal: subtotal,
                                  packageDiscount: packageDiscount,
                                  promoDiscount: discount,
                                ),
                          ),
                        );
                      },
                      child: Ink(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFFF8A00),
                              Color(0xFFFF5E00),
                            ],
                          ),
                          borderRadius:
                          BorderRadius.all(Radius.circular(30)),
                        ),
                        child: const Center(
                          child: Text(
                            "Proceed To Pay",
                            style: TextStyle(
                                fontSize: 18,
                                color: Colors.white),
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
      // floating support button here
    );
  }

  /// ================= CANCEL BOTTOM SHEET =================
  void _showCancelBottomSheet(BuildContext context,
      String bookingId,
      DateTime serviceDate,
      Timestamp? bookingDate,
      String status,) {
    CancelBookingBottomSheet.show(
      context: context,
      bookingId: bookingId,
      serviceDate: serviceDate,
      bookingDate: bookingDate,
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
                    fontWeight: FontWeight.w600,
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
        color = const Color(0xFFFF8A00);
        break;

      case "payment":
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
                fontWeight: FontWeight.bold,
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
            // color: const Color(0xFFFF8A00).withOpacity(0.1),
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
        // color: const Color(0xFFFF8A00).withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFF8A00),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Color(0xFFFF8A00),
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
              fontWeight: FontWeight.w600,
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
            isBold ? FontWeight.w600 : FontWeight.w400,
            color: textColor ??
                (isBold ? Colors.black : Colors.black54),
          ),
        ),
        Text(
          "${amount < 0 ? "- " : ""}₹ ${amount.abs().toStringAsFixed(2)}",
          style: TextStyle(
            fontSize: 15,
            fontWeight:
            isBold ? FontWeight.w600 : FontWeight.w400,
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
              fontWeight: FontWeight.w600,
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
    final bookingRef = FirebaseFirestore.instance
        .collection("bookings")
        .doc(bookingId);

    final snapshot = await bookingRef.get();

    if (!snapshot.exists) {
      return "Booking not found";
    }

    final data = snapshot.data()!;

    final oldPromo = data["appliedPromo"];

    /// SAME PROMO ALREADY APPLIED
    if (promo != null &&
        oldPromo != null &&
        oldPromo["code"] == promo["code"]) {
      return null;
    }

    List addons = data['addons'] ?? [];
    List categories = data['categories'] ?? [];

    double subtotal = 0;

    double packageDiscount =
    toDouble(data["packageDiscount"]);

    double promoBaseAmount =
        subtotal - packageDiscount;

    for (var cat in categories) {
      subtotal +=
          toDouble(cat['price']) * (cat['qty'] ?? 1);
    }

    for (var addon in addons) {
      subtotal +=
          toDouble(addon['price']) * (addon['qty'] ?? 1);
    }

    /// =========================
    /// 🔽 DECREASE OLD PROMO COUNT
    /// =========================
    if (oldPromo != null &&
        oldPromo["code"] != null) {
      final oldPromoQuery =
      await FirebaseFirestore.instance
          .collection("promoCodes")
          .where(
        "code",
        isEqualTo: oldPromo["code"],
      )
          .limit(1)
          .get();

      if (oldPromoQuery.docs.isNotEmpty) {
        await oldPromoQuery.docs.first.reference
            .update({
          "usedCount":
          FieldValue.increment(-1),
        });
      }
    }

    // ====================================
    // ❌ REMOVE PROMO
    // ====================================

    if (promo == null) {
      double gst = subtotal * 0.18;

      double finalAmount = subtotal + gst;

      await bookingRef.update({

        "appliedPromo": FieldValue.delete(),
        "promoCode": FieldValue.delete(),
        "promoAppliedAt": FieldValue.delete(),

        "discount": 0,

        "gst": gst,
        "cgst": gst / 2,
        "sgst": gst / 2,

        "finalAmount": finalAmount,
      });

      return null;
    }

    // ====================================
    // 🔍 VALIDATE PROMO
    // ====================================

    final promoQuery = await FirebaseFirestore.instance
        .collection("promoCodes")
        .where("code", isEqualTo: promo["code"])
        .limit(1)
        .get();

    if (promoQuery.docs.isEmpty) {
      return "Invalid promo code";
    }

    final promoDoc = promoQuery.docs.first;

    final promoData = promoDoc.data();

    // ====================================
    // 🔒 ACTIVE CHECK
    // ====================================

    if (!(promoData["isActive"] ?? false)) {
      return "Promo inactive";
    }

    // ====================================
    // ⏰ EXPIRY CHECK
    // ====================================

    if (promoData["expiryDate"] != null) {
      DateTime expiry =
      (promoData["expiryDate"] as Timestamp)
          .toDate();

      if (DateTime.now().isAfter(expiry)) {
        return "Promo expired";
      }
    }

    // ====================================
    // 💰 MIN ORDER CHECK
    // ====================================

    double minOrder =
    toDouble(promoData["minOrderValue"]);

    if (subtotal < minOrder) {
      return "Minimum order ₹${minOrder.toInt()} required";
    }

    // ====================================
    // 📦 SERVICE CHECK
    // ====================================

    List services =
        promoData["applicableServices"] ?? [];

    String normalize(String value) {
      return value
          .toLowerCase()
          .replaceAll(" ", "")
          .replaceAll("_", "")
          .trim();
    }

    bool validService = services.any(
          (s) =>
      normalize(s.toString()) ==
          normalize(data["serviceId"].toString()),
    );

    if (!validService) {
      return "Promo not valid for this service";
    }

    // ====================================
    // 🚫 USAGE LIMIT CHECK
    // ====================================

    int usedCount =
    (promoData["usedCount"] ?? 0);

    int usageLimit =
    (promoData["usageLimit"] ?? 0);

    if (
    usageLimit > 0 &&
        usedCount >= usageLimit
    ) {
      return "Promo fully used";
    }

    // ====================================
    // 🔒 USER LIMIT CHECK
    // ====================================

    final userBookings = await FirebaseFirestore
        .instance
        .collection("bookings")
        .where("userId",
        isEqualTo: data["userId"])
        .where("promoCode",
        isEqualTo: promo["code"])
        .get();

    int perUserLimit =
        promoData["perUserLimit"] ?? 1;

    if (userBookings.docs.length >=
        perUserLimit) {
      return "User limit reached";
    }

    // ====================================
    // 🎁 FIRST BOOKING ONLY CHECK
    // ====================================

    if (promoData["firstBookingOnly"] == true) {
      final bookings = await FirebaseFirestore.instance
          .collection("bookings")
          .where("userId", isEqualTo: data["userId"])
          .get();

      final previousBookings = bookings.docs.where(
            (doc) => doc.id != bookingId,
      );

      if (previousBookings.isNotEmpty) {
        return "Promo valid only for your first booking";
      }
    }

    // ====================================
    // 💸 CALCULATE DISCOUNT
    // ====================================

    double discount = 0;

    if (promoData["discountType"] ==
        "percentage") {
      discount =
          promoBaseAmount *
              ((promoData["discountValue"] ?? 0) /
                  100);

      double maxDiscount =
      toDouble(promoData["maxDiscount"]);

      if (maxDiscount > 0) {
        discount = discount.clamp(
            0,
            maxDiscount
        );
      }
    } else {
      discount = toDouble(
          promoData["discountValue"]);
    }

    if (discount > subtotal) {
      discount = subtotal;
    }

    // ====================================
    // 🧮 FINAL AMOUNT
    // ====================================

    double taxableAmount =
        subtotal -
            packageDiscount -
            discount;

    double gst =
        taxableAmount * 0.18;

    double finalAmount =
        taxableAmount + gst;

    /// =========================
    /// 🔼 INCREASE NEW PROMO COUNT
    /// =========================
    final promoRef = promoDoc.reference;

    await promoRef.update({
      "usedCount":
      FieldValue.increment(1),
    });

    // ====================================
    // 🔄 UPDATE BOOKING
    // ====================================

    await bookingRef.update({

      "appliedPromo": {

        "code": promoData["code"],
        "title": promoData["title"],
        "discountType":
        promoData["discountType"],
        "discountValue":
        promoData["discountValue"],
        "maxDiscount":
        promoData["maxDiscount"] ?? 0,
      },

      "promoCode": promoData["code"],

      "discount": discount,

      "gst": gst,
      "cgst": gst / 2,
      "sgst": gst / 2,

      "finalAmount": finalAmount,

      "promoAppliedAt":
      FieldValue.serverTimestamp(),
    });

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
    Timestamp? bookingDate,
    String status,
    String reason,) async {
  const allowedStatuses = [
    "pending",
    "searching_agent",
    "assigned",
  ];

  if (!allowedStatuses.contains(status)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Booking cannot be cancelled now",
        ),
      ),
    );
    return;
  }

  if (bookingDate != null) {
    final bookingCreatedTime = bookingDate.toDate();

    final difference =
    DateTime.now().difference(bookingCreatedTime);

    if (difference > const Duration(hours: 2)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Booking can only be cancelled within 2 hours of booking.",
          ),
        ),
      );
      return;
    }
  }

  await FirebaseFirestore.instance
      .collection("bookings")
      .doc(bookingId)
      .update({
    "status": "cancelled",
    "isActive": false,
    "cancelReason": reason,
    "cancelledAt": FieldValue.serverTimestamp(),
  });

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text("Booking cancelled successfully"),
      ),
    );
}

class BookingStepper extends StatelessWidget {
  final String status;

  const BookingStepper({super.key, required this.status});

  final List<Map<String, dynamic>> steps = const [
    {"key": "pending", "label": "PENDING", "icon": Icons.access_time},
    {"key": "assigned", "label": "ASSIGNED", "icon": Icons.people},
    {"key": "in_progress", "label": "IN PROGRESS", "icon": Icons.settings},
    {"key": "payment", "label": "PAYMENT", "icon": Icons.payment},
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
                          Color(0xFFFF8A00),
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
                          color: const Color(0xFFFF8A00).withOpacity(.35),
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
                  fontWeight: FontWeight.w600,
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