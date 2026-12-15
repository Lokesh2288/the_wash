import 'dart:math';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/services/app_settings_service.dart';
import '../core/models/tax_calculation.dart';
import '../core/models/booking_price_breakdown.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'add_address_screen.dart';
import 'address_list_screen.dart';
import 'booking_screen.dart';
import 'booking_details_page.dart';
import 'service_detail_page.dart';
import 'booking_confirmation_screen.dart';

String generateOtp() {
  final random = Random();
  return (1000 + random.nextInt(9000)).toString();
}

class BookingBottomSheet extends StatefulWidget {
  final String serviceId;
  final String serviceName;
  final Map<String, dynamic>? packageData;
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
  String? selectedSlot;
  String instructions = "";
  int addressCount = 0;
  Map<String, dynamic>? selectedAddress;

  static const Color primaryAccent = Color(0xFF101010);

  static const Color brandOrange = Color(0xFFFF5E00);

  // static const Color brandOrange = Color(0xFFFF5E00);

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

  final promoController = TextEditingController();
  bool applyingPromo = false;

  bool isCreatingBooking = false;

  @override
  void initState() {
    super.initState();
    if (widget.bookingId != null) {
      selectedSlot = widget.existingBooking?['timeSlot'];
    } else {
      selectFirstAvailableSlot();
    }

    if (widget.existingBooking != null) {
      final ts = widget.existingBooking!['serviceDate'];
      if (ts != null) {
        selectedDate = (ts as Timestamp).toDate();
      }
    }
    loadDefaultAddress();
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

  bool isSelectedSlotAvailable() {
    if (selectedSlot == null) return false;

    final slot = slots.firstWhere(
          (e) => e["label"] == selectedSlot,
      orElse: () => {},
    );

    if (slot.isEmpty) return false;

    return isSlotAvailable(slot["hour"]);
  }

  void selectFirstAvailableSlot() {
    selectedSlot = null;

    for (final slot in slots) {
      if (isSlotAvailable(slot["hour"])) {
        selectedSlot = slot["label"];
        break;
      }
    }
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
        ? isSelectedSlotAvailable()
        : selectedAddress != null &&
        isSelectedSlotAvailable();

    String _weekday(int day) {
      const days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
      return days[day - 1];
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 46,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 18),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.bookingId != null
                      ? "Reschedule Appointment"
                      : "Select Slot & Address",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.5,
                    color: primaryAccent,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.black87),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    padding: const EdgeInsets.all(8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                )
              ],
            ),
          ),
          const Divider(height: 20, thickness: 1, color: Color(0xFFF1F1F5)),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  Text(
                    "When should the professional arrive?",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 14),

                  SizedBox(
                    height: 84,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: 14,
                      itemBuilder: (context, index) {
                        final date = DateTime.now().add(Duration(days: index));
                        final isSelected = date.day == selectedDate.day &&
                            date.month == selectedDate.month &&
                            date.year == selectedDate.year;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedDate = date;
                              selectFirstAvailableSlot();
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 68,
                            margin: const EdgeInsets.only(right: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? brandOrange : Colors.grey
                                  .shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? brandOrange : Colors.grey
                                    .shade200,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  index == 0 ? "Today" : index == 1
                                      ? "Tomorrow"
                                      : _weekday(date.weekday),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.w500
                                        : FontWeight.w500,
                                    color: isSelected ? Colors.white
                                        .withOpacity(0.8) : Colors.grey
                                        .shade500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  date.day.toString(),
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : primaryAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 28),

                  const Row(
                    children: [
                      Icon(Icons.access_time_filled_rounded, size: 18,
                          color: primaryAccent),
                      SizedBox(width: 8),
                      Text(
                        "Available Slots",
                        style: TextStyle(fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: primaryAccent),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  /// SLOT GRID (Full-width grid system replacing Wrap)
                  hasAvailableSlots()
                      ? GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: slots.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3, // Balanced layout for time tokens
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 2.2, // Clean card proportion scaling
                    ),
                    itemBuilder: (context, index) {
                      final slot = slots[index];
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
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            color: !available
                                ? Colors.grey.shade100
                                : selected
                                ? brandOrange.withOpacity(0.08)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: !available
                                  ? Colors.transparent
                                  : selected
                                  ? brandOrange
                                  : Colors.grey.shade300,
                              width: selected ? 1.8 : 1.0,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              slot["label"],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w500
                                    : FontWeight.w500,
                                color: !available
                                    ? Colors.grey.shade400
                                    : selected
                                    ? brandOrange
                                    : primaryAccent,
                                decoration: !available ? TextDecoration
                                    .lineThrough : null,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  )
                      : Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded,
                            color: Colors.red.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Fully booked or elapsed for today. Try another date.",
                            style: TextStyle(fontSize: 13,
                                color: Colors.red.shade800,
                                fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (widget.bookingId == null) ...[
                    const SizedBox(height: 32),
                    const Row(
                      children: [
                        Icon(Icons.location_on_rounded, size: 18,
                            color: primaryAccent),
                        SizedBox(width: 8),
                        Text(
                          "Service Location",
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight
                              .w700, color: primaryAccent),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Container(
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            )
                          ]
                      ),
                      child: Column(
                        children: [
                          if (selectedAddress != null) ...[
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.home_work_rounded,
                                        color: primaryAccent, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment
                                          .start,
                                      children: [
                                        Text(
                                          selectedAddress!["label"] ??
                                              "Address",
                                          style: const TextStyle(fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                              color: primaryAccent),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          "${selectedAddress!["houseNo"]}, ${selectedAddress!["area"]}, ${selectedAddress!["city"]}, ${selectedAddress!["state"]} - ${selectedAddress!["pincode"]}",
                                          style: TextStyle(
                                              color: Colors.grey.shade600,
                                              fontSize: 13,
                                              height: 1.4),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1,
                                thickness: 1,
                                color: Color(0xFFF1F1F5)),
                          ],

                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    if (addressCount <= 1) {
                                      await Navigator.push(context,
                                          MaterialPageRoute(builder: (
                                              _) => const AddAddressScreen()));
                                      loadDefaultAddress();
                                    } else {
                                      final addressData = await Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) =>
                                          const AddressListScreen(
                                              isSelectionMode: true)));
                                      if (addressData != null) {
                                        setState(() =>
                                        selectedAddress =
                                        Map<String, dynamic>.from(addressData));
                                      }
                                    }
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment
                                          .center,
                                      children: [
                                        Icon(Icons
                                            .swap_horizontal_circle_outlined,
                                            size: 16,
                                            color: Colors.grey.shade700),
                                        const SizedBox(width: 6),
                                        Text(
                                          addressCount > 1
                                              ? "Change Address"
                                              : "Add Address",
                                          style: TextStyle(fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.grey.shade700),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Container(width: 1,
                                  height: 24,
                                  color: Colors.grey.shade200),
                              Expanded(
                                child: InkWell(
                                  onTap: getCurrentLocationAddress,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment
                                          .center,
                                      children: [
                                        const Icon(
                                            Icons.my_location_rounded, size: 16,
                                            color: brandOrange),
                                        const SizedBox(width: 6),
                                        Text(
                                          "GPS Current",
                                          style: TextStyle(fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.grey.shade700),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (widget.bookingId == null) ...[
                    const SizedBox(height: 28),
                    const Row(
                      children: [
                        Icon(Icons.sticky_note_2_rounded, size: 18,
                            color: primaryAccent),
                        SizedBox(width: 8),
                        Text(
                          "Add Delivery/Service Instructions",
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight
                              .w700, color: primaryAccent),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      maxLines: 2,
                      onChanged: (val) => instructions = val,
                      style: const TextStyle(
                          fontSize: 14, color: primaryAccent),
                      decoration: InputDecoration(
                        hintText: "e.g., Ring bell twice, drop at reception, etc.",
                        hintStyle: TextStyle(color: Colors.grey.shade400,
                            fontSize: 13),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.all(16),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: Colors.grey.shade400),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),

          Container(
            padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery
                .of(context)
                .padding
                .bottom + 10),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                )
              ],
            ),
            child: Row(
              children: [
                if (widget.bookingId == null)
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          selectedSlot ?? "Select a time slot",
                          style: const TextStyle(fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: primaryAccent),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "${_weekday(selectedDate.weekday)}, ${selectedDate
                              .day} ${const [
                            "",
                            "Jan",
                            "Feb",
                            "Mar",
                            "Apr",
                            "May",
                            "Jun",
                            "Jul",
                            "Aug",
                            "Sep",
                            "Oct",
                            "Nov",
                            "Dec"
                          ][selectedDate.month]}",
                          style: TextStyle(fontSize: 12,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  flex: 6,
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canProceed ? brandOrange : Colors
                            .grey.shade300,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30)),
                      ),
                      onPressed: !canProceed || isCreatingBooking
                          ? null
                          : () async {
                        if (!isSelectedSlotAvailable()) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  "Please select an available time slot."),
                            ),
                          );
                          return;
                        }
                        if (widget.bookingId != null) {
                          final newDateTime = DateTime(
                              selectedDate.year, selectedDate.month,
                              selectedDate.day);
                          final bookingStatus = widget
                              .existingBooking?["status"] ?? "";

                          if (bookingStatus == "cancelled") {
                            final startDate = DateTime(
                                selectedDate.year, selectedDate.month,
                                selectedDate.day);
                            final endDate = startDate.add(
                                const Duration(days: 1));
                            final activeBookings = await FirebaseFirestore
                                .instance
                                .collection("bookings")
                                .where("userId",
                                isEqualTo: FirebaseAuth.instance.currentUser!
                                    .uid)
                                .where("serviceId", isEqualTo: widget.serviceId)
                                .where("serviceDate",
                                isGreaterThanOrEqualTo: Timestamp.fromDate(
                                    startDate))
                                .where("serviceDate",
                                isLessThan: Timestamp.fromDate(endDate))
                                .get();

                            final activeStatuses = [
                              "pending",
                              "searching_agent",
                              "assigned",
                              "on_the_way",
                              "at_location",
                              "in_progress",
                              "payment"
                            ];
                            final alreadyExists = activeBookings.docs.any((
                                doc) {
                              if (doc.id == widget.bookingId) return false;
                              return activeStatuses.contains(
                                  doc["status"] ?? "");
                            });

                            if (alreadyExists) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text(
                                    "You already have an active booking for this service.")),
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

                          await FirebaseFirestore.instance.collection(
                              "bookings").doc(widget.bookingId).update(
                              updateData);
                          if (!mounted) return;
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(bookingStatus == "cancelled"
                                ? "Booking reactivated successfully"
                                : "Booking updated")),
                          );
                        } else {
                          if (isCreatingBooking) return;

                          setState(() {
                            isCreatingBooking = true;
                          });

                          try {
                            final bookingId = await createBooking();

                            if (!mounted) return;

                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    BookingConfirmationScreen(
                                      bookingId: bookingId,
                                    ),
                              ),
                            );
                          } catch (e, stackTrace) {
                            debugPrint("BOOKING ERROR: $e");
                            debugPrintStack(stackTrace: stackTrace);

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Booking failed: $e"),
                              ),
                            );
                          } finally {
                            if (mounted) {
                              setState(() {
                                isCreatingBooking = false;
                              });
                            }
                          }
                        }
                      },
                      child: isCreatingBooking && widget.bookingId == null
                          ? const SizedBox(
                        height: 21,
                        width: 21,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.3,
                          color: Colors.white,
                        ),
                      )
                          : Text(
                        widget.bookingId != null
                            ? "Reschedule Now"
                            : "Confirm Booking",
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Future<String> generateCustomBookingId() async {
    final firestore = FirebaseFirestore.instance;
    List<String> serviceWords = widget.serviceName.trim().split(" ");
    String servicePrefix = serviceWords.take(2).map((word) =>
    word.isNotEmpty
        ? word[0].toUpperCase()
        : "").join();
    if (servicePrefix.isEmpty) servicePrefix = "SV";
    String city = selectedAddress?["city"] ?? "MDS";
    city = city.replaceAll(" ", "").toUpperCase();
    String cityCode = city.length >= 3 ? city.substring(0, 3) : city.padRight(
        3, 'X');
    String prefix = "$servicePrefix$cityCode";
    final counterRef = firestore.collection("booking_counters").doc(prefix);

    return firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(counterRef);
      int lastNumber = snapshot.exists
          ? (snapshot.data()?["lastNumber"] ?? 0)
          : 0;
      int newNumber = lastNumber + 1;
      transaction.set(counterRef,
          {"lastNumber": newNumber, "updatedAt": FieldValue.serverTimestamp()});
      String formattedNumber = newNumber.toString().padLeft(6, '0');
      return "$prefix$formattedNumber";
    });
  }

  Future<String> createBooking() async {
    final user = FirebaseAuth.instance.currentUser!;
    final userDoc = await FirebaseFirestore.instance.collection("users").doc(
        user.uid).get();
    final userData = userDoc.data() ?? {};
    final userName = userData["name"] ?? "";
    final phone = userData["phone"] ?? user.phoneNumber ?? "";

    List<Map<String, dynamic>> categories = [];
    widget.selectedCategories.forEach((name, qty) {
      categories.add({
        "name": name,
        "price": widget.categoryPrices[name] ?? 0,
        "qty": qty
      });
    });

    List<Map<String, dynamic>> addons = [];
    widget.selectedAddons.forEach((id, qty) {
      final addon = widget.addonsData[id];
      if (addon != null) {
        addons.add(
            {"name": addon["name"], "price": addon["price"], "qty": qty});
      }
    });

    final priceBreakdown = BookingPriceBreakdown.calculate(
      selectedCategories: widget.selectedCategories,
      categoryPrices: widget.categoryPrices,
      selectedAddons: widget.selectedAddons,
      addonsData: widget.addonsData,
      packageData: widget.packageData,
      appliedPromo: widget.appliedPromo,
    );

    final price = priceBreakdown.categorySubtotal;
    final addonsPrice = priceBreakdown.addonsSubtotal;
    final originalSubtotal = priceBreakdown.subtotal;
    final packageDiscount = priceBreakdown.packageDiscount;
    final packageDiscountPercent = toDouble(
      widget.packageData?['discountPercentage'],
    );
    final subtotal = priceBreakdown.subtotalAfterPackageDiscount;
    final discount = priceBreakdown.promoDiscount;
    final taxableBase = priceBreakdown.payableBeforeTax;
    String? promoCode;
    Map<String, dynamic>? appliedPromo;

    if (widget.appliedPromo != null) {
      final promo = widget.appliedPromo!;
      promoCode = promo['code']?.toString();
      appliedPromo = {
        'code': promo['code'],
        'title': promo['title'],
        'discountType': promo['discountType'],
        'discountValue': promo['discountValue'],
        'maxDiscount': promo['maxDiscount'],
      };
    }

    // Keep the settings snapshot on the booking so historical invoices never
    // change when an administrator updates tax configuration later.
    Map<String, dynamic> taxSettings = {};
    try {
      taxSettings = await AppSettingsService.instance.getTaxSettings();
    } catch (e) {
      debugPrint('Tax settings unavailable; using legacy 18% GST: $e');
    }
    final taxCalculation = TaxCalculator.calculate(
      amount: taxableBase,
      settings: taxSettings,
    );
    final taxableAmount = taxCalculation.taxableAmount;
    final gst = taxCalculation.gstAmount;
    final cgst = taxCalculation.cgstAmount;
    final sgst = taxCalculation.sgstAmount;
    final finalAmount = taxCalculation.totalAmount;

    Map<String, dynamic> address = selectedAddress ?? {};
    GeoPoint? geoPoint = (selectedAddress != null &&
        selectedAddress!["lat"] != null && selectedAddress!["lng"] != null)
        ? GeoPoint(selectedAddress!["lat"], selectedAddress!["lng"])
        : null;

    final serviceDate = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    String otp = generateOtp();
    final customBookingId = await generateCustomBookingId();

    final bookingRef =
    FirebaseFirestore.instance.collection("bookings").doc();

    await bookingRef.set({
      "bookingId": customBookingId,
      "userId": user.uid,
      "userName": userName,
      "phone": phone,
      "serviceId": widget.serviceId,
      "serviceName": widget.serviceName,
      "packageId": widget.packageData?["id"] ?? "",
      "packageName": widget.packageData?["name"] ?? "",
      "categories": categories,
      "addons": addons,
      "price": price,
      "addonsPrice": addonsPrice,
      "totalAmount": subtotal,
      "listSubtotal": originalSubtotal,
      "packageDiscount": packageDiscount,
      "packageDiscountPercentage": packageDiscountPercent,
      "discount": discount,
      "promoCode": promoCode,
      "taxableAmount": taxableAmount,
      "gst": gst,
      "cgst": cgst,
      "sgst": sgst,
      "igst": taxCalculation.igstAmount,
      "gstPercentage": taxCalculation.gstPercent,
      "taxEnabled": taxCalculation.taxEnabled,
      "pricesIncludeTax": taxCalculation.pricesIncludeTax,
      "taxSettingsSnapshot": {
        "taxEnabled": taxCalculation.taxEnabled,
        "gstPercent": taxCalculation.gstPercent,
        "pricesIncludeTax": taxCalculation.pricesIncludeTax,
        "cgstPercent": taxSettings['cgstPercent'] ??
            taxCalculation.gstPercent / 2,
        "sgstPercent": taxSettings['sgstPercent'] ??
            taxCalculation.gstPercent / 2,
        "igstPercent": taxSettings['igstPercent'] ?? taxCalculation.gstPercent,
      },
      "appliedPromo": appliedPromo,
      "promoAppliedAt": appliedPromo != null
          ? FieldValue.serverTimestamp()
          : null,
      "finalAmount": finalAmount,
      "address": address,
      "location": geoPoint,
      "bookingDate": FieldValue.serverTimestamp(),
      "serviceDate": Timestamp.fromDate(serviceDate),
      "timeSlot": selectedSlot,
      "instructions": instructions,
      "status": "pending",
      "otp": otp,
      "otpVerified": false,
      "agentId": null,
      "agentName": null,
      "agentPhone": null,
      "paymentStatus": "pending",
      "paymentMethod": "cash",
      "rating": null,
      "retryCount": 0,
      "lastRetryAt": null,
      "review": null,
      "isActive": true,
      "createdAt": FieldValue.serverTimestamp(),
    });
    return bookingRef.id;
  }

  Future<void> getCurrentLocationAddress() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) =>
            AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: const Text("Location Required"),
              content: const Text(
                  "Please enable location services to use your current location."),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context),
                    child: const Text("OK"))
              ],
            ),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied)
      permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location permission is required")));
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
    List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude, position.longitude);
    Placemark place = placemarks.first;
    final city = (place.locality ?? "").trim();
    final isSupported = await _isServiceableLocation(city);

    if (!isSupported) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) =>
            AlertDialog(
              title: const Text("Service Not Available"),
              content: Text("Sorry! We are currently not serving in $city."),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context),
                    child: const Text("OK"))
              ],
            ),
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

  Future<bool> _isServiceableLocation(String city) async {
    final services = await FirebaseFirestore.instance
        .collection("services")
        .get();
    final Set<String> areas = {};
    for (final doc in services.docs) {
      final serviceAreas = List<String>.from(doc.data()["serviceArea"] ?? []);
      for (final area in serviceAreas) {
        areas.add(area.toLowerCase().trim());
      }
    }
    return areas.contains(city.toLowerCase().trim());
  }
}