import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'home_screen.dart';
import 'booking_details_page.dart';
import 'payment_page.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with SingleTickerProviderStateMixin {

  late TabController _tabController;

  final ScrollController _upcomingController = ScrollController();
  final ScrollController _completedController = ScrollController();
  final ScrollController _cancelledController = ScrollController();

  int _upcomingVisible = 4;
  int _completedVisible = 4;
  int _cancelledVisible = 4;

  int _getVisibleCount(String type) {
    switch (type) {
      case "upcoming":
        return _upcomingVisible;

      case "completed":
        return _completedVisible;

      case "cancelled":
        return _cancelledVisible;

      default:
        return 4;
    }
  }

  ScrollController _getController(String type) {
    switch (type) {
      case "upcoming":
        return _upcomingController;

      case "completed":
        return _completedController;

      case "cancelled":
        return _cancelledController;

      default:
        return _upcomingController;
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this,);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  /// ================= CANCEL BOTTOM SHEET =================
  void _showCancelBottomSheet(BuildContext context,
      String bookingId,
      DateTime serviceDate,
      String status,) {
    String reason = "I booked by accident";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Expanded(
                          child: Center(
                            child: Text(
                              "Cancel your booking",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 40)
                      ],
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      "Reason for cancelling",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),

                    const SizedBox(height: 10),

                    DropdownButtonFormField<String>(
                      initialValue: reason,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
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
                        setState(() {
                          reason = value!;
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        "No cancellation fee accrued.\n\nYou can update your booking details from the button below without penalty while your booking is pending provider confirmation.",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade900,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: () async {
                          Navigator.pop(context);

                          await _cancelBooking(
                            context,
                            bookingId,
                            serviceDate,
                            status,
                            reason,
                          );
                        },
                        child: const Text(
                          "Cancel booking",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: Color(0xFFFF8A00),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: const Text(
                          "Reschedule",
                          style: TextStyle(
                            color: Color(0xFFFF8A00),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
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

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Please login")),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
            size: 20,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => HomeScreen(),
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
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
      ),

      body: Column(
        children: [

          /// TOP FILTER TABS
          Container(
            height: 46,
            margin: const EdgeInsets.only(
              top: 8,
              bottom: 10,
            ),

            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                _BookingTabChip(
                  title: "Upcoming",
                  selected: _tabController.index == 0,
                  onTap: () {
                    setState(() {
                      _tabController.animateTo(0);
                    });
                  },
                ),

                const SizedBox(width: 10),

                _BookingTabChip(
                  title: "Completed",
                  selected: _tabController.index == 1,
                  onTap: () {
                    setState(() {
                      _tabController.animateTo(1);
                    });
                  },
                ),

                const SizedBox(width: 10),

                _BookingTabChip(
                  title: "Cancelled",
                  selected: _tabController.index == 2,
                  onTap: () {
                    setState(() {
                      _tabController.animateTo(2);
                    });
                  },
                ),
              ],
            ),
          ),

          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFFEDEDED),
          ),

          Expanded(
            child: Container(

              color: const Color(0xFFF8F9FA),

              child: TabBarView(
                controller: _tabController,
                children: [

                  /// UPCOMING
                  _buildBookingList(user.uid, "upcoming"),

                  /// COMPLETED
                  _buildBookingList(user.uid, "completed"),

                  /// CANCELLED
                  _buildBookingList(user.uid, "cancelled"),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ================= BOOKING LIST =================
  Widget _buildBookingList(String userId, String type) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("bookings")
          .where("userId", isEqualTo: userId)
          .orderBy("serviceDate", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData) {
          return const SizedBox();
        }

        List<QueryDocumentSnapshot> bookings = snapshot.data!.docs;

        /// FILTER BOOKINGS
        bookings = bookings.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          String status = data["status"] ?? "";

          if (type == "upcoming") {
            return status != "completed" && status != "cancelled";
          }

          if (type == "completed") {
            return status == "completed";
          }

          if (type == "cancelled") {
            return status == "cancelled";
          }

          return true;
        }).toList();

        final visibleCount = _getVisibleCount(type);
        final displayedBookings = bookings.take(visibleCount).toList();
        final hasMore = bookings.length > displayedBookings.length;

        /// ================= EMPTY STATE =================
        if (bookings.isEmpty) {
          String image = "";
          String title = "";
          String subtitle = "";

          if (type == "upcoming") {
            image = "assets/images/no_booking.png";
            title = "No Upcoming Bookings";
            subtitle = "Book a service and relax while we handle the rest";
          }

          if (type == "completed") {
            image = "assets/images/no_completed_booking.png";
            title = "No Previous/Completed Bookings";
            subtitle = "Completed services will appear here";
          }

          if (type == "cancelled") {
            image = "assets/images/no_cancelled_booking.png";
            title = "No Cancelled Bookings";
            subtitle = "Cancelled bookings will appear here";
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  Image.asset(
                    image,
                    height: 180,
                  ),

                  const SizedBox(height: 20),

                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),

                  /// BOOK NOW BUTTON ONLY FOR UPCOMING
                  if (type == "upcoming") ...[
                    const SizedBox(height: 25),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF8A00),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 30, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: () {

                        /// Navigate to service selection page
                        Navigator.pop(context);
                      },
                      child: const Text(
                        "Book Now",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ]
                ],
              ),
            ),
          );
        }

        /// ================= BOOKING LIST =================
        return ListView.builder(
          key: PageStorageKey(type),
          controller: _getController(type),
          padding: const EdgeInsets.all(16),
          itemCount: displayedBookings.length + (hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == displayedBookings.length) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        if (type == "upcoming") {
                          _upcomingVisible += 4;
                        } else if (type == "completed") {
                          _completedVisible += 4;
                        } else if (type == "cancelled") {
                          _cancelledVisible += 4;
                        }
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: Color(0xFFFF8A00),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                    child: const Text(
                      "Load More",
                      style: TextStyle(
                        color: Color(0xFFFF8A00),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            }
            final booking = displayedBookings[index];
            final data = booking.data() as Map<String, dynamic>;

            DateTime serviceDate =
            (data['serviceDate'] as Timestamp).toDate();

            return _bookingCard(
              context,
              booking.id,
              data,
              serviceDate,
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
    /// ================= SERVICE ICON =================
    String serviceId = data['serviceId'] ?? "";
    String status = data['status'] ?? "pending";
    String iconPath;

    switch (serviceId) {
      case "car_wash":
        iconPath = "assets/images/icons/car_wash.png";
        break;

      case "ac_cleaning":
        iconPath = "assets/images/icons/ac_cleaning.png";
        break;

      case "solar_cleaning":
        iconPath =
        "assets/images/icons/roofsolar_cleaning.png";
        break;

      case "pick&drop_laundry":
        iconPath =
        "assets/images/icons/pick&drop_laundry.png";
        break;

      case "watertank_cleaning":
        iconPath =
        "assets/images/icons/watertank_cleaning.png";
        break;

      default:
        iconPath = "assets/images/icons/cleaning.png";
    }

    /// ================= STATUS BADGE =================
    Color statusColor;
    String statusText;

    switch (status) {
      case "searching_agent":
        statusColor = Colors.green;
        statusText = "Searching agent";
        break;

      case "pending":
        statusColor = Colors.grey;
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

      case "payment":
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
        statusColor = Colors.grey;
        statusText = status;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [

          /// TOP SECTION
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [

                /// HEADER
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [

                    Expanded(
                      child: Text(
                        data['serviceName'] ??
                            "Cleaning Service",
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [

                          Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w500,
                              fontSize: 10,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                /// MIDDLE CONTENT
                Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [

                    /// ICON
                    Container(
                      width: 65,
                      height: 65,
                      child: Image.asset(
                        iconPath,
                        fit: BoxFit.contain,
                      ),
                    ),

                    const SizedBox(width: 14),

                    /// DETAILS
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [

                          Text(
                            "Booking Id: #${data['bookingId'] ?? bookingId}",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: Colors.grey.shade600,
                            ),
                          ),

                          const SizedBox(height: 12),

                          Row(
                            children: [

                              Icon(
                                Icons.calendar_month_rounded,
                                size: 15,
                                color: Colors.grey.shade600,
                              ),

                              const SizedBox(width: 6),

                              Text(
                                DateFormat('dd MMM yyyy').format(serviceDate),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),

                              const SizedBox(width: 14),

                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade400,
                                  shape: BoxShape.circle,
                                ),
                              ),

                              const SizedBox(width: 14),

                              Icon(
                                Icons.access_time_rounded,
                                size: 15,
                                color: Colors.grey.shade600,
                              ),

                              const SizedBox(width: 6),

                              Expanded(
                                child: Text(
                                  data['timeSlot'] ?? "",
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          /// DIVIDER
          const DashedLine(),

          /// BOTTOM SECTION
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            child: Row(
              children: [

                /// PRICE SECTION
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [

                      Text(
                        "₹${data['totalAmount']}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(width: 6),

                      const Text(
                        "(Excl. Taxes)",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                          fontWeight: FontWeight.w400,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),

                /// RIGHT SIDE BUTTONS
                Row(
                  children: [

                    /// DETAILS BUTTON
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
                          horizontal: 18,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFFF8A00),
                              Color(0xFFFF5E00),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Text(
                          "View Details",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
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
      ),
    );
  }

  /// ================= ACTION BUTTONS =================
  Widget _actionButtons({
    required BuildContext context,
    required String bookingId,
    required String status,
    required DateTime serviceDate,
    required String paymentStatus,
    required double amount,
  }) {
    List<Widget> actions = [];

    actions.add(_textAction(
      label: "View Booking",
      color: Colors.black54,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                BookingDetailsPage(bookingId: bookingId),
          ),
        );
      },
    ));

    if (status == "pending" || status == "assigned") {
      actions.add(_verticalDivider());

      actions.add(_textAction(
        label: "Cancel Booking",
        color: Colors.red,
        onTap: () =>
            _showCancelBottomSheet(
              context,
              bookingId,
              serviceDate,
              status,
            ),
      ));
    }

    if (paymentStatus == "pending" && status == "payment") {
      actions.add(_verticalDivider());

      actions.add(_textAction(
        label: "Make Payment",
        color: Colors.blue,
        onTap: () {
          double subtotal = amount / 1.18; // reverse GST
          double gst = amount - subtotal;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  PaymentPage(
                    bookingId: bookingId,
                    amount: amount,
                    subtotal: subtotal,
                    cgst: gst / 2,
                    sgst: gst / 2,
                  ),
            ),
          );
        },
      ));
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: actions,
    );
  }

  Widget _textAction({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  /// ================= CANCEL BOOKING =================
  Future<void> _cancelBooking(BuildContext context,
      String bookingId,
      DateTime serviceDate,
      String status,
      String reason,) async {
    if (status == "in-progress" || status == "completed") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Booking cannot be cancelled now")),
      );
      return;
    }

    if (serviceDate
        .difference(DateTime.now())
        .inHours < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "Cancellation allowed only 2 hours before service")),
      );
      return;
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

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Booking Cancelled")),
    );
  }

  Widget _cardProgress(String status) {
    if (status == "cancelled") {
      return Row(
        children: const [
          Icon(Icons.cancel, color: Colors.red),
          SizedBox(width: 8),
          Text(
            "Booking Cancelled",
            style: TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    final steps = ["pending", "assigned", "in_progress", "completed"];

    int currentIndex = steps.indexOf(status);

    if (currentIndex == -1) currentIndex = 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(steps.length, (index) {
        bool isReached = index <= currentIndex;

        return Expanded(
          child: Column(
            children: [

              Row(
                children: [

                  CircleAvatar(
                    radius: 10,
                    backgroundColor: isReached
                        ? const Color(0xFFFF8A00)
                        : Colors.grey.shade300,
                  ),

                  if (index != steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 3,
                        color: isReached
                            ? const Color(0xFFFF8A00)
                            : Colors.grey.shade300,
                      ),
                    )
                ],
              ),

              const SizedBox(height: 6),

              Text(
                steps[index].toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  color: isReached
                      ? Colors.black
                      : Colors.grey,
                ),
              )
            ],
          ),
        );
      }),
    );
  }

  /// ================= MODERN STATUS BADGE =================
  Widget _modernStatusBadge(String status) {
    Color color;

    switch (status) {
      case "completed":
        color = Colors.green;
        break;

      case "cancelled":
        color = Colors.red;
        break;

      case "assigned":
        color = Colors.blue;
        break;

      case "in_progress":
        color = Colors.purple;
        break;

      case "payment":
        color = Colors.teal;
        break;

      default:
        color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status
            .replaceAll("_", " ")
            .toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  /// ================= MODERN PROGRESS =================
  Widget _modernProgress(String status) {
    final steps = [
      "pending",
      "assigned",
      "in_progress",
      "completed",
    ];

    final labels = [
      "Confirmed",
      "Assigned",
      "In Progress",
      "Completed",
    ];

    int currentIndex = steps.indexOf(status);

    if (currentIndex == -1) {
      currentIndex = 0;
    }

    return Row(
      children: List.generate(steps.length, (index) {
        bool completed = index <= currentIndex;

        return Expanded(
          child: Column(
            children: [

              Row(
                children: [

                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: completed
                          ? Colors.green
                          : Colors.grey.shade300,
                    ),
                    child: Icon(
                      completed
                          ? Icons.check
                          : Icons.circle,
                      color: Colors.white,
                      size: completed ? 18 : 10,
                    ),
                  ),

                  if (index != steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: completed
                              ? Colors.green
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 10),

              Text(
                labels[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: completed
                      ? Colors.black87
                      : Colors.grey,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  /// ================= MODERN BUTTON =================
  Widget _modernButton({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: color.withOpacity(0.25),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            Icon(
              icon,
              color: color,
              size: 20,
            ),

            const SizedBox(width: 8),

            Text(
              title,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _upcomingController.dispose();
    _completedController.dispose();
    _cancelledController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Widget _verticalDivider() {
    return Container(
      height: 18,
      width: 1,
      color: Colors.grey.shade400,
    );
  }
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
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  color: Colors.grey.shade400,
                ),
          ),
        );
      },
    );
  }
}

class _BookingTabChip extends StatelessWidget {

  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _BookingTabChip({
    required this.title,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(

      onTap: onTap,

      child: AnimatedContainer(

        duration: const Duration(milliseconds: 220),

        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),

        decoration: BoxDecoration(

          color: selected
              ? const Color(0xFF424242)
              : const Color(0xFFF0F0F5),

          borderRadius: BorderRadius.circular(20),
        ),

        child: Text(

          title,

          style: TextStyle(

            fontSize: 12,
            fontWeight: FontWeight.w500,

            color: selected
                ? Colors.white
                : Colors.black87,
          ),
        ),
      ),
    );
  }
}