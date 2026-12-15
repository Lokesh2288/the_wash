import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/services/cancellation_service.dart';

import 'home_screen.dart';
import 'booking_details_page.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _bgSurface = Color(0xFFF8F9FA);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _mutedText = Color(0xFF696969);
  static const Color _borderColor = Color(0xFFE5E7EB);
  static const int _pageStep = 10;

  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _filterIconKey = GlobalKey();

  String searchQuery = "";
  String selectedStatusFilter =
      "all"; // "all", "upcoming", "completed", "cancelled"
  String selectedServiceFilter =
      "all"; // "all", "car_wash", "ac_cleaning", "solar_cleaning", "pick&drop_laundry", "watertank_cleaning", "cleaning"
  String selectedDatePreset =
      "all_time"; // "all_time", "this_month", "last_30", "custom"
  DateTimeRange? selectedDateRange;
  int visibleCount = _pageStep;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isActiveBooking(Map<String, dynamic> data) {
    if (data["isActive"] == false) return false;
    final String status =
    (data["status"] ?? "pending").toString().trim().toLowerCase();
    if (status == "completed" ||
        status == "cancelled" ||
        status == "canceled") {
      return false;
    }
    return true;
  }

  void _applyDatePreset(String preset) async {
    final now = DateTime.now();
    if (preset == "all_time") {
      setState(() {
        selectedDatePreset = "all_time";
        selectedDateRange = null;
        visibleCount = _pageStep;
      });
    } else if (preset == "this_month") {
      final start = DateTime(now.year, now.month, 1);
      setState(() {
        selectedDatePreset = "this_month";
        selectedDateRange = DateTimeRange(start: start, end: now);
        visibleCount = _pageStep;
      });
    } else if (preset == "last_30") {
      final start = now.subtract(const Duration(days: 30));
      setState(() {
        selectedDatePreset = "last_30";
        selectedDateRange = DateTimeRange(start: start, end: now);
        visibleCount = _pageStep;
      });
    } else if (preset == "custom") {
      await _showCustomDateBottomSheet();
    }
  }

  Future<void> _showCustomDateBottomSheet() async {
    final picked = await showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _CustomDateRangeBottomSheet(
            initialRange: selectedDateRange,
          ),
    );

    if (picked != null) {
      setState(() {
        selectedDatePreset = "custom";
        selectedDateRange = picked;
        visibleCount = _pageStep;
      });
    }
  }

  Future<void> _openFilterMenu() async {
    const statusOptions = [
      ("all", "All Statuses"),
      ("upcoming", "Upcoming"),
      ("completed", "Completed"),
      ("cancelled", "Cancelled"),
    ];

    const serviceOptions = [
      ("all", "All Services"),
      ("car_wash", "Car Wash"),
      ("ac_cleaning", "AC Cleaning"),
      ("solar_cleaning", "Solar Cleaning"),
      ("pick&drop_laundry", "Laundry"),
      ("watertank_cleaning", "Water Tank"),
      ("cleaning", "Cleaning"),
    ];

    final RenderBox? buttonBox =
    _filterIconKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? overlayBox =
    Overlay
        .of(context)
        .context
        .findRenderObject() as RenderBox?;

    if (buttonBox == null || overlayBox == null) return;

    final Offset topRight = buttonBox.localToGlobal(
      Offset(buttonBox.size.width, buttonBox.size.height + 6),
      ancestor: overlayBox,
    );

    final selected = await showMenu<String>(
      context: context,
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _borderColor),
      ),
      position: RelativeRect.fromLTRB(
        topRight.dx - 210,
        topRight.dy,
        overlayBox.size.width - topRight.dx,
        0,
      ),
      items: [
        const PopupMenuItem<String>(
          enabled: false,
          height: 30,
          child: Text(
            "BOOKING STATUS",
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.7,
              color: _mutedText,
            ),
          ),
        ),
        for (final item in statusOptions)
          PopupMenuItem<String>(
            value: "status:${item.$1}",
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item.$2,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selectedStatusFilter == item.$1
                        ? FontWeight.w500
                        : FontWeight.w500,
                    color: selectedStatusFilter == item.$1
                        ? _primaryOrange
                        : _inkDark,
                  ),
                ),
                if (selectedStatusFilter == item.$1)
                  const Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: _primaryOrange,
                  ),
              ],
            ),
          ),
        const PopupMenuDivider(height: 8),
        const PopupMenuItem<String>(
          enabled: false,
          height: 30,
          child: Text(
            "SERVICE TYPE",
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.7,
              color: _mutedText,
            ),
          ),
        ),
        for (final item in serviceOptions)
          PopupMenuItem<String>(
            value: "service:${item.$1}",
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item.$2,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selectedServiceFilter == item.$1
                        ? FontWeight.w500
                        : FontWeight.w500,
                    color: selectedServiceFilter == item.$1
                        ? _primaryOrange
                        : _inkDark,
                  ),
                ),
                if (selectedServiceFilter == item.$1)
                  const Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: _primaryOrange,
                  ),
              ],
            ),
          ),
      ],
    );

    if (selected != null) {
      setState(() {
        if (selected.startsWith("status:")) {
          selectedStatusFilter = selected.replaceFirst("status:", "");
        } else if (selected.startsWith("service:")) {
          selectedServiceFilter = selected.replaceFirst("service:", "");
        }
        visibleCount = _pageStep;
      });
    }
  }

  bool _matchesStatusFilter(Map<String, dynamic> data, String statusFilter) {
    if (statusFilter == "all") return true;
    final String status = (data["status"] ?? "").toString();
    if (statusFilter == "upcoming") {
      return status != "completed" && status != "cancelled";
    }
    if (statusFilter == "completed") {
      return status == "completed";
    }
    if (statusFilter == "cancelled") {
      return status == "cancelled";
    }
    return true;
  }

  bool _matchesServiceFilter(Map<String, dynamic> data, String filter) {
    if (filter == "all") return true;
    final sid =
    (data["serviceId"] ?? "cleaning").toString().trim().toLowerCase();
    final normalized = sid.isEmpty ? "cleaning" : sid;
    return normalized == filter;
  }

  bool _matchesSearch(Map<String, dynamic> data, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;

    final serviceName = (data["serviceName"] ?? "").toString().toLowerCase();
    final bookingCode = (data["bookingId"] ?? "").toString().toLowerCase();
    final timeSlot = (data["timeSlot"] ?? "").toString().toLowerCase();
    final price =
    (data["totalAmount"] ?? data["amount"] ?? data["price"] ?? "")
        .toString()
        .toLowerCase();

    return serviceName.contains(q) ||
        bookingCode.contains(q) ||
        timeSlot.contains(q) ||
        price.contains(q);
  }

  String _formatPrice(Map<String, dynamic> data) {
    final raw = data['totalAmount'] ?? data['amount'] ?? data['price'] ?? 0;
    if (raw is num) {
      final hasDecimals = raw % 1 != 0;
      final formatter = NumberFormat(
        hasDecimals ? '#,##,##0.00' : '#,##,##0',
        'en_IN',
      );
      return "₹${formatter.format(raw)}";
    }
    final parsed =
    num.tryParse(raw.toString().replaceAll(RegExp(r'[^\d.]'), ''));
    if (parsed != null) {
      final hasDecimals = parsed % 1 != 0;
      final formatter = NumberFormat(
        hasDecimals ? '#,##,##0.00' : '#,##,##0',
        'en_IN',
      );
      return "₹${formatter.format(parsed)}";
    }
    return "₹0";
  }

  /// ================= CANCEL BOTTOM SHEET =================
  void _showCancelBottomSheet(BuildContext context,
      String bookingId,
      DateTime serviceDate,
      String timeSlot,
      String status,) {
    String reason = "I booked by accident";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery
                      .of(context)
                      .viewInsets
                      .bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _borderColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                              Icons.close_rounded, color: _inkDark),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Expanded(
                          child: Center(
                            child: Text(
                              "Cancel your booking",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: _inkDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Reason for cancelling",
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: _inkDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: reason,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _borderColor),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: "I booked by accident",
                          child: Text("I booked by accident"),
                        ),
                        DropdownMenuItem(
                          value: "Changed my plans",
                          child: Text("Changed my plans"),
                        ),
                        DropdownMenuItem(
                          value: "Booked wrong service",
                          child: Text("Booked wrong service"),
                        ),
                        DropdownMenuItem(
                          value: "Not available at home",
                          child: Text("Not available at home"),
                        ),
                        DropdownMenuItem(
                          value: "Agent delay",
                          child: Text("Agent delay"),
                        ),
                        DropdownMenuItem(
                          value: "Other",
                          child: Text("Other"),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setSheetState(() {
                            reason = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _primaryOrangeSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _primaryOrange.withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Text(
                        "No cancellation fee accrued.\n\nYou can update your booking details from the button below without penalty while your booking is pending provider confirmation.",
                        style: TextStyle(
                          fontSize: 13,
                          color: _mutedText,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryOrange,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          Navigator.pop(context);
                          await _cancelBooking(
                            context,
                            bookingId,
                            serviceDate,
                            timeSlot,
                            status,
                            reason,
                          );
                        },
                        child: const Text(
                          "Cancel booking",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: _primaryOrange,
                            width: 1.2,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          "Keep Booking",
                          style: TextStyle(
                            color: _primaryOrange,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// ================= UI =================
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final bool hasActiveFilter =
        selectedStatusFilter != "all" || selectedServiceFilter != "all";

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Please login")),
      );
    }

    return Scaffold(
      backgroundColor: _bgSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _inkDark,
            size: 20,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const HomeScreen(),
                ),
                    (route) => false,
              );
            }
          },
        ),
        title: const Text(
          "My Bookings",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: _inkDark,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: Column(
        children: [

          /// SEARCH FIELD + FILTER DROPDOWN BUTTON
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) =>
                        setState(() {
                          searchQuery = value;
                          visibleCount = _pageStep;
                        }),
                    style: const TextStyle(fontSize: 14, color: _inkDark),
                    decoration: InputDecoration(
                      hintText: "Search bookings",
                      hintStyle:
                      const TextStyle(color: _mutedText, fontSize: 14),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _mutedText,
                        size: 20,
                      ),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: _mutedText,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            searchQuery = "";
                            visibleCount = _pageStep;
                          });
                        },
                      )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _primaryOrange),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  key: _filterIconKey,
                  onTap: _openFilterMenu,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: hasActiveFilter ? _primaryOrangeSoft : Colors
                          .white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hasActiveFilter ? _primaryOrange : _borderColor,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.filter_alt_outlined,
                          size: 21,
                          color: hasActiveFilter ? _primaryOrange : _inkDark,
                        ),
                        if (hasActiveFilter)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: _primaryOrange,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// DATE FILTER PILLS BAR
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.only(top: 2, bottom: 10),
            child: SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _DateFilterChip(
                    label: "All Time",
                    icon: Icons.history_rounded,
                    selected: selectedDatePreset == "all_time",
                    onTap: () => _applyDatePreset("all_time"),
                  ),
                  const SizedBox(width: 8),
                  _DateFilterChip(
                    label: "This Month",
                    selected: selectedDatePreset == "this_month",
                    onTap: () => _applyDatePreset("this_month"),
                  ),
                  const SizedBox(width: 8),
                  _DateFilterChip(
                    label: "Last 30 Days",
                    selected: selectedDatePreset == "last_30",
                    onTap: () => _applyDatePreset("last_30"),
                  ),
                  const SizedBox(width: 8),
                  _DateFilterChip(
                    label: selectedDatePreset == "custom" &&
                        selectedDateRange != null
                        ? "${DateFormat('dd MMM').format(
                        selectedDateRange!.start)} - ${DateFormat('dd MMM')
                        .format(selectedDateRange!.end)}"
                        : "Custom Range",
                    icon: Icons.calendar_today_rounded,
                    selected: selectedDatePreset == "custom",
                    onTap: () => _applyDatePreset("custom"),
                    hasActiveCustom: selectedDatePreset == "custom",
                    onClear: () => _applyDatePreset("all_time"),
                  ),
                ],
              ),
            ),
          ),

          const Divider(
            height: 1,
            thickness: 1,
            color: _borderColor,
          ),

          Expanded(
            child: _buildBookingList(user.uid),
          ),
        ],
      ),
    );
  }

  /// ================= BOOKING LIST =================
  Widget _buildBookingList(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("bookings")
          .where("userId", isEqualTo: userId)
          .orderBy("serviceDate", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: _primaryOrange,
            ),
          );
        }

        if (!snapshot.hasData) {
          return const SizedBox();
        }

        final List<QueryDocumentSnapshot> filteredBookings =
        snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;

          if (!_matchesStatusFilter(data, selectedStatusFilter)) {
            return false;
          }

          if (!_matchesServiceFilter(data, selectedServiceFilter)) {
            return false;
          }

          if (!_matchesSearch(data, searchQuery)) {
            return false;
          }

          if (selectedDateRange != null && data["serviceDate"] != null) {
            final serviceDate = (data["serviceDate"] as Timestamp).toDate();
            if (serviceDate.isBefore(selectedDateRange!.start) ||
                serviceDate.isAfter(
                  selectedDateRange!.end.add(const Duration(days: 1)),
                )) {
              return false;
            }
          }

          return true;
        }).toList()
          ..sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aActive = _isActiveBooking(aData) ? 0 : 1;
            final bActive = _isActiveBooking(bData) ? 0 : 1;
            if (aActive != bActive) return aActive.compareTo(bActive);

            final aDate = (aData['serviceDate'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final bDate = (bData['serviceDate'] as Timestamp?)?.toDate() ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return bDate.compareTo(aDate);
          });

        final visibleBookings = filteredBookings.take(visibleCount).toList();
        final bool hasMore = filteredBookings.length > visibleCount;

        /// ================= EMPTY STATE =================
        if (filteredBookings.isEmpty) {
          final bool hasActiveFilters = selectedStatusFilter != "all" ||
              selectedServiceFilter != "all" ||
              searchQuery
                  .trim()
                  .isNotEmpty ||
              selectedDateRange != null;

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      "assets/images/no_booking.png",
                      height: 150,
                      errorBuilder: (_, __, ___) =>
                      const Icon(
                        Icons.event_busy_rounded,
                        size: 44,
                        color: _mutedText,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      hasActiveFilters
                          ? "No bookings found"
                          : "No Bookings Yet",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: _inkDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasActiveFilters
                          ? "Try switching filters, search terms, or date range."
                          : "Book a service and relax while we handle the rest",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: _mutedText,
                      ),
                    ),
                    if (!hasActiveFilters) ...[
                      const SizedBox(height: 20),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryOrange,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Book Now",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }

        /// ================= GROUPED BOOKING LIST (ACTIVE ON TOP, MMM yyyy) =================
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: visibleBookings.length + (hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == visibleBookings.length) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextButton(
                    onPressed: () => setState(() => visibleCount += _pageStep),
                    style: TextButton.styleFrom(
                      foregroundColor: _primaryOrange,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    child: const Text(
                      "Load more",
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                        decorationColor: _primaryOrange,
                      ),
                    ),
                  ),
                ),
              );
            }

            final booking = visibleBookings[index];
            final data = booking.data() as Map<String, dynamic>;
            final Timestamp? rawDate = data['serviceDate'] as Timestamp?;
            final DateTime serviceDate = rawDate?.toDate() ?? DateTime.now();
            final bool isActive = _isActiveBooking(data);
            final String sectionKey = isActive
                ? "Active Bookings"
                : DateFormat('MMM yyyy').format(serviceDate);

            String? sectionHeader;
            if (index == 0) {
              sectionHeader = sectionKey;
            } else {
              final prevData =
              visibleBookings[index - 1].data() as Map<String, dynamic>;
              final prevDate =
                  (prevData['serviceDate'] as Timestamp?)?.toDate() ??
                      DateTime.now();
              final prevSectionKey = _isActiveBooking(prevData)
                  ? "Active Bookings"
                  : DateFormat('MMM yyyy').format(prevDate);
              if (sectionKey != prevSectionKey) {
                sectionHeader = sectionKey;
              }
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sectionHeader != null)
                  Padding(
                    padding: EdgeInsets.only(
                      top: index == 0 ? 2 : 16,
                      bottom: 8,
                    ),
                    child: Text(
                      sectionHeader,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: _inkDark,
                      ),
                    ),
                  ),
                _bookingCard(
                  context,
                  booking.id,
                  data,
                  serviceDate,
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _bookingCard(BuildContext context,
      String bookingId,
      Map<String, dynamic> data,
      DateTime serviceDate,) {
    final String serviceId = data['serviceId'] ?? "";
    final String status = data['status'] ?? "pending";
    final String serviceName = (data['serviceName'] ?? "").toString().trim();
    final String displayServiceName =
    serviceName.isEmpty ? "Cleaning Service" : serviceName;
    final String displayBookingId = (data['bookingId'] ?? bookingId).toString();
    final String formattedPrice = _formatPrice(data);

    String iconPath;
    switch (serviceId) {
      case "car_wash":
        iconPath = "assets/images/icons/car_wash.png";
        break;
      case "ac_cleaning":
        iconPath = "assets/images/icons/ac_cleaning.png";
        break;
      case "solar_cleaning":
        iconPath = "assets/images/icons/roofsolar_cleaning.png";
        break;
      case "pick&drop_laundry":
        iconPath = "assets/images/icons/pick&drop_laundry.png";
        break;
      case "watertank_cleaning":
        iconPath = "assets/images/icons/watertank_cleaning.png";
        break;
      default:
        iconPath = "assets/images/icons/cleaning.png";
    }

    Color statusColor;
    String statusText;
    switch (status) {
      case "searching_agent":
        statusColor = Colors.green;
        statusText = "Searching agent";
        break;
      case "pending":
        statusColor = _mutedText;
        statusText = "Pending";
        break;
      case "assigned":
        statusColor = Colors.blue;
        statusText = "Assigned";
        break;
      case "on_the_way":
        statusColor = Colors.blue;
        statusText = "On the way";
        break;
      case "at_location":
        statusColor = Colors.green;
        statusText = "Agent Arrived";
        break;
      case "in_progress":
        statusColor = Colors.purple;
        statusText = "Agent working";
        break;
      case "payment_pending":
        statusColor = Colors.teal;
        statusText = "Payment";
        break;
      case "cancelled":
        statusColor = Colors.red;
        statusText = "Cancelled";
        break;
      case "completed":
        statusColor = Colors.green;
        statusText = "Completed";
        break;
      default:
        statusColor = _mutedText;
        statusText = status;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [

          /// TOP & MIDDLE SECTION (SERVICE NAME + BOOKING ID IN SAME COLUMN)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Image.asset(
                    iconPath,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                    const Icon(
                      Icons.cleaning_services_rounded,
                      color: _mutedText,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                /// SAME COLUMN FOR SERVICE NAME + BOOKING ID + SCHEDULE
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayServiceName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: _inkDark,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  "#$displayBookingId",
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: _mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              statusText,
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.w500,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_rounded,
                            size: 14,
                            color: _mutedText,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            DateFormat('dd MMM yyyy').format(serviceDate),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: _inkDark,
                            ),
                          ),
                          if ((data['timeSlot'] ?? "")
                              .toString()
                              .isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: _mutedText,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(
                              Icons.access_time_rounded,
                              size: 14,
                              color: _mutedText,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                data['timeSlot'].toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: _inkDark,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, thickness: 1, color: _borderColor),

          /// BOTTOM SECTION
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formattedPrice,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: _inkDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        "(Excl. Taxes)",
                        style: TextStyle(
                          fontSize: 12,
                          color: _mutedText,
                          fontWeight: FontWeight.w400,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            BookingDetailsPage(
                              bookingId: bookingId,
                            ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _primaryOrange,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      "View Details",
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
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
  }

  /// ================= CANCEL BOOKING =================
  Future<void> _cancelBooking(BuildContext context,
      String bookingId,
      DateTime serviceDate,
      String timeSlot,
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
      ..showSnackBar(
        SnackBar(content: Text(result.message)),
      );
  }

}

class _DateFilterChip extends StatelessWidget {
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _bgSurface = Color(0xFFF8F9FA);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _borderColor = Color(0xFFE5E7EB);

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final bool hasActiveCustom;
  final VoidCallback? onClear;

  const _DateFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.hasActiveCustom = false,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : _inkDark,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: selected ? Colors.white : _inkDark,
            ),
          ),
          if (hasActiveCustom && onClear != null) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onClear,
              child: const Icon(
                Icons.close_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: _primaryOrange,
      backgroundColor: _bgSurface,
      side: BorderSide(
        color: selected ? _primaryOrange : _borderColor,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _CustomDateRangeBottomSheet extends StatefulWidget {
  final DateTimeRange? initialRange;

  const _CustomDateRangeBottomSheet({this.initialRange});

  @override
  State<_CustomDateRangeBottomSheet> createState() =>
      _CustomDateRangeBottomSheetState();
}

class _CustomDateRangeBottomSheetState
    extends State<_CustomDateRangeBottomSheet> {
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _borderColor = Color(0xFFE5E7EB);

  DateTimeRange? _selectedRange;

  @override
  void initState() {
    super.initState();
    _selectedRange = widget.initialRange;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: _borderColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Select Custom Date Range",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: _inkDark,
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: _borderColor),
            ),
            tileColor: _primaryOrangeSoft.withValues(alpha: 0.35),
            leading: const Icon(
              Icons.calendar_month_rounded,
              color: _primaryOrange,
            ),
            title: Text(
              _selectedRange == null
                  ? "Tap to select range"
                  : "${DateFormat('dd MMM yyyy').format(
                  _selectedRange!.start)} - ${DateFormat('dd MMM yyyy').format(
                  _selectedRange!.end)}",
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: _inkDark,
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: _inkDark),
            onTap: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2022),
                lastDate: DateTime.now(),
                initialDateRange: _selectedRange,
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: _primaryOrange,
                        onPrimary: Colors.white,
                        surface: Colors.white,
                        onSurface: _inkDark,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setState(() => _selectedRange = picked);
              }
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryOrange,
                disabledBackgroundColor: _borderColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              onPressed: _selectedRange == null
                  ? null
                  : () => Navigator.pop(context, _selectedRange),
              child: const Text(
                "Apply Filter",
                style: TextStyle(
                  fontSize: 15.5,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}