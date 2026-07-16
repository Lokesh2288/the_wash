import 'dart:math';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'add_address_screen.dart';
import 'address_list_screen.dart';
import 'booking_screen.dart';
import 'booking_details_page.dart';
import 'service_detail_page.dart';

String generateOtp() {
  final random = Random();
  return (1000 + random.nextInt(9000)).toString();
}

class BookingBottomSheet extends StatefulWidget {
  final String serviceId;
  final String serviceName;
  final Map<String, dynamic>? packageData;

  // final List<String> selectedAddons;
  final Map<String, int> selectedAddons;
  final String? selectedCategoryId;

  final Map<String, int> selectedCategories;
  final Map<String, double> categoryPrices;
  final Map<String, dynamic> addonsData;
  final Map<String, dynamic>? appliedPromo;

  final String? bookingId;
  final Map<String, dynamic>? existingBooking;

  const BookingBottomSheet({
    super.key,
    required this.serviceId,
    required this.serviceName,
    required this.packageData,
    required this.selectedAddons,
    required this.selectedCategories,
    required this.categoryPrices,
    required this.addonsData,
    this.selectedCategoryId,
    this.bookingId,
    this.existingBooking,
    this.appliedPromo,
  });

  @override
  State<BookingBottomSheet> createState() => _BookingBottomSheetState();
}

class _BookingBottomSheetState extends State<BookingBottomSheet> {

  DateTime selectedDate = DateTime.now();
  late String selectedSlot;
  String instructions = "";

  int addressCount = 0;

  Map<String, dynamic>? selectedAddress;

  final List<Map<String, dynamic>> slots = [
    {"label": "09:00 AM", "hour": 9},
    {"label": "10:00 AM", "hour": 10},
    {"label": "11:00 AM", "hour": 11},
    {"label": "12:00 PM", "hour": 12},
    {"label": "02:00 PM", "hour": 14},
    {"label": "03:00 PM", "hour": 15},
    {"label": "04:00 PM", "hour": 16},
    {"label": "05:00 PM", "hour": 17},
    {"label": "06:00 PM", "hour": 18},
    {"label": "07:00 PM", "hour": 19},
  ];

  double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    return double.tryParse(value.toString()) ?? 0.0;
  }

  final promoController =
  TextEditingController();

  bool applyingPromo = false;

  @override
  void initState() {
    super.initState();
    selectedSlot = widget.existingBooking?['timeSlot'] ?? "09:00 AM";

    if (widget.existingBooking != null) {
      final ts = widget.existingBooking!['serviceDate'];
      if (ts != null) {
        selectedDate = (ts as Timestamp).toDate();
      }
    }
    loadDefaultAddress();

    final promoController =
    TextEditingController();

    bool applyingPromo = false;
  }

  bool hasAvailableSlots() {
    for (var slot in slots) {
      if (isSlotAvailable(slot["hour"])) {
        return true;
      }
    }
    return false;
  }

  bool isSlotAvailable(int hour) {
    final now = DateTime.now();

    final selected = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      hour,
    );

    return selected.isAfter(now);
  }

  void loadDefaultAddress() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final addressSnapshot = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .collection("addresses")
        .get();

    addressCount = addressSnapshot.docs.length;

    if (addressSnapshot.docs.isNotEmpty) {
      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .get();

      final defaultAddressId = userDoc.data()?["defaultAddressId"];

      if (defaultAddressId != null) {
        final addressDoc = await FirebaseFirestore.instance
            .collection("users")
            .doc(uid)
            .collection("addresses")
            .doc(defaultAddressId)
            .get();

        if (!mounted) return;

        if (addressDoc.exists) {
          setState(() {
            selectedAddress = addressDoc.data();
            selectedAddress?["id"] = addressDoc.id;
          });
        }
      }
    }

    if (!mounted) return;

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final canProceed = widget.bookingId != null
        ? hasAvailableSlots()
        : selectedAddress != null && hasAvailableSlots();

    String _weekday(int day) {
      const days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
      return days[day - 1];
    }

    return SafeArea(
      child: Container(
        height: MediaQuery
            .of(context)
            .size
            .height * .85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          children: [

            /// HEADER
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Schedule & Location",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            /// SCROLL
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: IntrinsicHeight(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      /// DATE SELECTOR
                      SizedBox(
                        height: 90,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: 14,
                          itemBuilder: (context, index) {
                            final date = DateTime.now().add(
                                Duration(days: index));

                            final isSelected =
                                date.day == selectedDate.day &&
                                    date.month == selectedDate.month &&
                                    date.year == selectedDate.year;

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedDate = date;
                                });
                              },

                              child: Container(
                                width: 70,
                                margin: const EdgeInsets.only(right: 12),

                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFFF8A00)
                                      : Colors.white,

                                  borderRadius: BorderRadius.circular(16),

                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFFFF8A00)
                                        : Colors.grey.shade300,
                                  ),
                                ),

                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [

                                    Text(
                                      _weekday(date.weekday),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors
                                            .grey,
                                      ),
                                    ),

                                    const SizedBox(height: 6),

                                    Text(
                                      date.day.toString(),
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors
                                            .black,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 30),

                      const Text(
                        "Available Slots",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 15),

                      /// SLOT GRID
                      hasAvailableSlots()
                          ? Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: slots.map((slot) {
                          final available = isSlotAvailable(slot["hour"]);
                          final selected = slot["label"] == selectedSlot;

                          return GestureDetector(
                            onTap: available
                                ? () {
                              setState(() {
                                selectedSlot = slot["label"];
                              });
                            }
                                : null,

                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12),

                              decoration: BoxDecoration(
                                color: !available
                                    ? Colors.grey.shade200
                                    : selected
                                    ? Colors.white
                                    : Colors.grey.shade100,

                                borderRadius: BorderRadius.circular(12),

                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFFFF8A00)
                                      : Colors.grey.shade300,
                                ),
                              ),

                              child: Text(
                                slot["label"],
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: !available
                                      ? Colors.grey
                                      : selected
                                      ? const Color(0xFFFF8A00)
                                      : Colors.black87,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      )

                          : Container(
                        padding: const EdgeInsets.all(18),

                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.green.shade200),
                        ),

                        child: const Row(
                          children: [

                            Icon(Icons.event_busy, color: Colors.green),

                            SizedBox(width: 12),

                            Expanded(
                              child: Text(
                                "No slots available for the selected date. Please choose another date.",
                                style: TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),

                      /// 📍 SERVICE ADDRESS (HIDE COMPLETELY IN RESCHEDULE)
                      if (widget.bookingId == null) ...[
                        const SizedBox(height: 30),
                        const Text(
                          "Service Address",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 12),

                        /// ADDRESS UI
                        if (selectedAddress != null)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.location_on,
                                    color: Color(0xFFFF8A00),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment
                                        .start,
                                    children: [
                                      Text(
                                        selectedAddress!["label"] ?? "",
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        "${selectedAddress!["houseNo"]}, "
                                            "${selectedAddress!["area"]}, "
                                            "${selectedAddress!["city"]}, "
                                            "${selectedAddress!["state"]} - "
                                            "${selectedAddress!["pincode"]}",
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 15),

                        /// ADDRESS BUTTON
                        GestureDetector(
                          onTap: () async {
                            if (addressCount <= 1) {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AddAddressScreen(),
                                ),
                              );
                              if (!mounted) return;
                              loadDefaultAddress();
                            } else {
                              final addressData = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                  const AddressListScreen(
                                      isSelectionMode: true),
                                ),
                              );

                              if (!mounted) return;

                              if (addressData != null) {
                                setState(() {
                                  selectedAddress =
                                  Map<String, dynamic>.from(addressData);
                                });
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF8A00).withOpacity(
                                        0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.location_on_outlined,
                                    color: Color(0xFFFF8A00),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    addressCount > 1
                                        ? "Select Different Address"
                                        : "Add New Address",
                                  ),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        /// CURRENT LOCATION
                        GestureDetector(
                          onTap: getCurrentLocationAddress,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF8A00).withOpacity(
                                        0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.my_location,
                                    color: Color(0xFFFF8A00),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const Expanded(
                                  child: Text("Use Current Location"),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 30), // ✅ NOW INSIDE CONDITION
                      ],

                      /// 📝 SPECIAL INSTRUCTIONS (NEW BOOKING ONLY)
                      if (widget.bookingId == null) ...[
                        const Text(
                          "Special Instructions",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.edit_note_rounded,
                                    color: Colors.grey.shade600,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Add notes for the service provider",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              TextField(
                                maxLines: 3,
                                onChanged: (val) {
                                  instructions = val;
                                },
                                decoration: InputDecoration(
                                  hintText:
                                  "e.g. Handle white clothes separately...",
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            /// BOOK BUTTON
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),

                child: SizedBox(
                  width: double.infinity,
                  height: 56,

                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      backgroundColor: Colors.transparent,
                    ),

                    onPressed: !canProceed
                        ? null
                        : () async {
                      if (widget.bookingId != null) {
                        final newDateTime = DateTime(
                          selectedDate.year,
                          selectedDate.month,
                          selectedDate.day,
                        );

                        final bookingStatus =
                            widget.existingBooking?["status"] ?? "";

                        if (bookingStatus == "cancelled") {
                          final startDate = DateTime(
                            selectedDate.year,
                            selectedDate.month,
                            selectedDate.day,
                          );

                          final endDate = startDate.add(
                            const Duration(days: 1),
                          );

                          final activeBookings =
                          await FirebaseFirestore.instance
                              .collection("bookings")
                              .where(
                            "userId",
                            isEqualTo: FirebaseAuth.instance.currentUser!.uid,
                          )
                              .where(
                            "serviceId",
                            isEqualTo: widget.serviceId,
                          )
                              .where(
                            "serviceDate",
                            isGreaterThanOrEqualTo: Timestamp.fromDate(
                                startDate),
                          )
                              .where(
                            "serviceDate",
                            isLessThan: Timestamp.fromDate(endDate),
                          )
                              .get();

                          final activeStatuses = [
                            "pending",
                            "searching_agent",
                            "assigned",
                            "on_the_way",
                            "at_location",
                            "in_progress",
                            "payment",
                          ];

                          final alreadyExists = activeBookings.docs.any((doc) {
                            if (doc.id == widget.bookingId) return false;

                            final status = doc["status"] ?? "";
                            return activeStatuses.contains(status);
                          });

                          if (alreadyExists) {
                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "You already have an active booking for this service.",
                                ),
                              ),
                            );

                            return;
                          }
                        }

                        Map<String, dynamic> updateData = {
                          "serviceDate": Timestamp.fromDate(newDateTime),
                          "timeSlot": selectedSlot,
                          "rescheduledAt": Timestamp.now(),
                        };

                        if (bookingStatus == "cancelled") {
                          updateData.addAll({
                            "status": "pending",
                            "isActive": true,
                            "cancelReason": FieldValue.delete(),
                            "cancelledAt": FieldValue.delete(),
                            "agentId": null,
                            "agentName": null,
                            "agentPhone": null,
                          });
                        }

                        await FirebaseFirestore.instance
                            .collection("bookings")
                            .doc(widget.bookingId)
                            .update(updateData);

                        if (!mounted) return;

                        Navigator.pop(context);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              bookingStatus == "cancelled"
                                  ? "Booking reactivated successfully"
                                  : "Booking updated",
                            ),
                          ),
                        );
                      } else {
                        /// ➕ CREATE NEW
                        try {
                          final bookingId = await createBooking();

                          if (!mounted) return;

                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  BookingDetailsPage(
                                    bookingId: bookingId,
                                  ),
                            ),
                          );
                        } catch (e) {
                          debugPrint("BOOKING ERROR: $e");

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                e.toString(),
                              ),
                            ),
                          );
                        }
                      }
                    },

                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: !canProceed
                            ? const LinearGradient(
                          colors: [Colors.grey, Colors.grey],
                        )
                            : const LinearGradient(
                          colors: [
                            Color(0xFFFF8A00),
                            Color(0xFFFF5E00),
                          ],
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(30),
                        ),
                      ),

                      child: const Center(
                        child: Text(
                          "Confirm Booking",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String> generateCustomBookingId() async {
    final firestore = FirebaseFirestore.instance;

    /// ==============================
    /// GENERATE SERVICE PREFIX
    /// ==============================
    List<String> serviceWords =
    widget.serviceName.trim().split(" ");

    String servicePrefix = serviceWords
        .take(2)
        .map((word) =>
    word.isNotEmpty
        ? word[0].toUpperCase()
        : "")
        .join();

    /// Fallback
    if (servicePrefix.isEmpty) {
      servicePrefix = "SV";
    }

    /// ==============================
    /// GENERATE CITY CODE
    /// ==============================

    String city =
        selectedAddress?["city"] ?? "MDS";

    city = city
        .replaceAll(" ", "")
        .toUpperCase();

    /// First 3 letters
    String cityCode = city.length >= 3
        ? city.substring(0, 3)
        : city.padRight(3, 'X');

    /// ==============================
    /// FINAL PREFIX
    /// ==============================

    String prefix = "$servicePrefix$cityCode";

    /// ==============================
    /// FIRESTORE COUNTER
    /// ==============================

    final counterRef = firestore
        .collection("booking_counters")
        .doc(prefix);

    return firestore.runTransaction((transaction) async {
      final snapshot =
      await transaction.get(counterRef);

      int lastNumber = 0;

      if (snapshot.exists) {
        lastNumber =
            snapshot.data()?["lastNumber"] ?? 0;
      }

      int newNumber = lastNumber + 1;

      transaction.set(counterRef, {
        "lastNumber": newNumber,
        "updatedAt": FieldValue.serverTimestamp(),
      });

      /// ==============================
      /// FORMAT NUMBER
      /// ==============================

      String formattedNumber =
      newNumber.toString().padLeft(6, '0');

      /// ==============================
      /// FINAL BOOKING ID
      /// ==============================

      return "$prefix$formattedNumber";
    });
  }

  Future<String> createBooking() async {
    final user = FirebaseAuth.instance.currentUser!;

    final userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    final userData = userDoc.data() ?? {};

    final userName = userData["name"] ?? "";
    final phone = userData["phone"] ?? user.phoneNumber ?? "";

    /// BUILD CATEGORY ARRAY
    List<Map<String, dynamic>> categories = [];

    widget.selectedCategories.forEach((name, qty) {
      categories.add({
        "name": name,
        "price": widget.categoryPrices[name] ?? 0,
        "qty": qty,
      });
    });

    /// BUILD ADDONS ARRAY
    List<Map<String, dynamic>> addons = [];

    widget.selectedAddons.forEach((id, qty) {
      final addon = widget.addonsData[id];

      if (addon != null) {
        addons.add({
          "name": addon["name"],
          "price": addon["price"],
          "qty": qty,
        });
      }
    });

    /// CALCULATE CATEGORY PRICE
    double price = 0;
    for (var c in categories) {
      price += (c["price"] * c["qty"]);
    }

    /// CALCULATE ADDONS PRICE
    double addonsPrice = 0;
    for (var a in addons) {
      addonsPrice += (a["price"] * a["qty"]);
    }

    double subtotal = price + addonsPrice;

    final packageDiscountPercent =
    toDouble(widget.packageData?["discountPercentage"]);

    double packageDiscount = 0;

    if (packageDiscountPercent > 0) {
      packageDiscount =
          subtotal * packageDiscountPercent / 100;

      subtotal -= packageDiscount;
    }

    double discount = 0;
    String? promoCode;
    Map<String, dynamic>? appliedPromo;

    if (widget.appliedPromo != null) {
      final promo = widget.appliedPromo!;

      promoCode = promo["code"];

      appliedPromo = {
        "code": promo["code"],
        "title": promo["title"],
        "discountType": promo["discountType"],
        "discountValue": promo["discountValue"],
        "maxDiscount": promo["maxDiscount"],
      };

      final discountValue =
      toDouble(promo["discountValue"]);

      final maxDiscount =
      toDouble(promo["maxDiscount"]);

      if (promo["discountType"] == "percentage") {
        discount =
            subtotal * (discountValue / 100);

        if (promo["maxDiscount"] != null) {
          discount = min(discount, maxDiscount);
        }
      } else {
        discount = discountValue;
      }
    }

    double taxableAmount = subtotal - discount;

    // safety
    if (taxableAmount < 0) taxableAmount = 0;

    /// GST
    double gst = taxableAmount * 0.18;
    double cgst = gst / 2;
    double sgst = gst / 2;

    /// FINAL AMOUNT
    double finalAmount = taxableAmount + gst;

    /// ADDRESS
    Map<String, dynamic> address = selectedAddress ?? {};

    /// CREATE GEOPOINT LOCATION
    GeoPoint? geoPoint;

    if (selectedAddress != null &&
        selectedAddress!["lat"] != null &&
        selectedAddress!["lng"] != null) {
      geoPoint = GeoPoint(
        selectedAddress!["lat"],
        selectedAddress!["lng"],
      );
    }

    /// SERVICE DATE
    final serviceDate = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    String otp = generateOtp();

    /// GENERATE CUSTOM BOOKING ID
    final customBookingId =
    await generateCustomBookingId();

    /// CREATE BOOKING DOCUMENT
    final bookingRef =
    FirebaseFirestore.instance.collection("bookings").doc();

    await bookingRef.set({

      /// BOOKING INFO
      "bookingId": customBookingId,

      /// USER INFO
      "userId": user.uid,
      "userName": userName,
      "phone": phone,

      /// SERVICE INFO
      "serviceId": widget.serviceId,
      "serviceName": widget.serviceName,

      /// PACKAGE INFO
      "packageId": widget.packageData?["id"] ?? "",
      "packageName": widget.packageData?["name"] ?? "",

      /// ITEMS
      "categories": categories,
      "addons": addons,

      /// PRICE
      "price": price,
      "addonsPrice": addonsPrice,
      "totalAmount": subtotal,

      "packageDiscount": packageDiscount,
      "packageDiscountPercentage": packageDiscountPercent,

      "discount": discount,
      "promoCode": promoCode,

      "taxableAmount": taxableAmount,

      "gst": gst,
      "cgst": cgst,
      "sgst": sgst,

      "appliedPromo": appliedPromo,
      "promoAppliedAt": appliedPromo != null
          ? FieldValue.serverTimestamp()
          : null,

      "finalAmount": finalAmount,

      /// ADDRESS
      "address": address,

      /// LOCATION (GeoPoint)
      "location": geoPoint,

      /// TIME
      "bookingDate": FieldValue.serverTimestamp(),
      "serviceDate": Timestamp.fromDate(serviceDate),
      "timeSlot": selectedSlot,

      "instructions": instructions,

      /// STATUS
      "status": "pending",

      ///SET OTP
      "otp": otp,
      "otpVerified": false,

      /// AGENT
      "agentId": null,
      "agentName": null,
      "agentPhone": null,

      /// PAYMENT
      "paymentStatus": "pending",
      "paymentMethod": "cash",

      /// REVIEW
      "rating": null,
      "retryCount": 0,
      "lastRetryAt": null,
      "review": null,
      "isActive": true,
    });
    return bookingRef.id;
  }

  Future<void> getCurrentLocationAddress() async {

    /// CHECK LOCATION SERVICES
    bool serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              "Location Required",
            ),
            content: const Text(
              "Please enable location services to use your current location.",
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text("OK"),
              ),
            ],
          );
        },
      );

      return;
    }

    /// CHECK PERMISSION
    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission =
      await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Location permission is required",
          ),
        ),
      );

      return;
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Location permission permanently denied",
          ),
        ),
      );

      return;
    }

    /// GET LOCATION
    Position position =
    await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    List<Placemark> placemarks =
    await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    Placemark place = placemarks.first;

    final city =
    (place.locality ?? "").trim();

    final isSupported =
    await _isServiceableLocation(city);

    if (!isSupported) {
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) {
          return AlertDialog(
            title: const Text(
              "Service Not Available",
            ),
            content: Text(
              "Sorry! We are currently not serving in $city.",
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text("OK"),
              ),
            ],
          );
        },
      );

      return;
    }

    setState(() {
      selectedAddress = {
        "label": "Current Location",
        "houseNo": place.street ?? "",
        "area": place.subLocality ?? "",
        "city": place.locality ?? "",
        "state": place.administrativeArea ?? "",
        "pincode": place.postalCode ?? "",
        "lat": position.latitude,
        "lng": position.longitude,
      };
    });
  }

  Future<bool> _isServiceableLocation(String city,) async {
    final services =
    await FirebaseFirestore.instance
        .collection("services")
        .get();

    final Set<String> areas = {};

    for (final doc in services.docs) {
      final data = doc.data();

      final serviceAreas =
      List<String>.from(
        data["serviceArea"] ?? [],
      );

      for (final area in serviceAreas) {
        areas.add(
          area.toLowerCase().trim(),
        );
      }
    }

    return areas.contains(
      city.toLowerCase().trim(),
    );
  }
}