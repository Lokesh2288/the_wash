import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../screens/booking_details_page.dart';
import 'dart:math';

class TodayBookingCardUI extends StatelessWidget {
  final String userId;

  const TodayBookingCardUI({super.key, required this.userId});

  DateTime getBookingDateTime(DateTime date, String timeSlot) {
    try {
      // Example: "10:00 AM - 11:00 AM"
      final startTime = timeSlot.split("-")[0].trim();

      final timeParts = startTime.split(" ");
      final hm = timeParts[0].split(":");

      int hour = int.parse(hm[0]);
      int minute = int.parse(hm[1]);

      final isPM = timeParts[1].toLowerCase() == "pm";

      if (isPM && hour != 12) hour += 12;
      if (!isPM && hour == 12) hour = 0;

      return DateTime(
        date.year,
        date.month,
        date.day,
        hour,
        minute,
      );
    } catch (e) {
      return date; // fallback
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("bookings")
          .where("userId", isEqualTo: userId)
          .where("isActive", isEqualTo: true)
          .where("serviceDate",
          isGreaterThanOrEqualTo: Timestamp.fromDate(
              DateTime(now.year, now.month, now.day)))
          .where("serviceDate",
          isLessThanOrEqualTo: Timestamp.fromDate(end))
          .orderBy("serviceDate") // ✅ important
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox();
        }

        final docs = snapshot.data!.docs;

        return SizedBox(
          height: 320,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;

              final rawDate = (data['serviceDate'] as Timestamp).toDate();
              final timeSlot = data['timeSlot'] ?? "";

              final bookingDateTime =
              getBookingDateTime(rawDate, timeSlot);

              return SizedBox(
                width: MediaQuery
                    .of(context)
                    .size
                    .width * 0.85,
                child: _ModernCard(
                  serviceName: data['serviceName'] ?? "Service",
                  serviceStatus: data['status'] ?? "Status",
                  tags: data['tags'] ?? [],
                  timeSlot: timeSlot,
                  bookingTime: bookingDateTime,
                  bookingId: docs[index].id,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ModernCard extends StatefulWidget {
  final String serviceName;
  final String serviceStatus;
  final String timeSlot;
  final DateTime bookingTime;
  final String bookingId;
  final List<dynamic> tags;

  const _ModernCard({
    required this.serviceName,
    required this.serviceStatus,
    required this.timeSlot,
    required this.bookingTime,
    required this.bookingId,
    required this.tags,
  });

  @override
  State<_ModernCard> createState() => _ModernCardState();
}

class _ModernCardState extends State<_ModernCard> {
  Duration remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  void _tick() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      final diff = widget.bookingTime.difference(DateTime.now());

      if (mounted) {
        setState(() {
          remaining = diff.isNegative ? Duration.zero : diff;
        });
      }
      return mounted;
    });
  }

  String two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final h = two(remaining.inHours);
    final m = two(remaining.inMinutes.remainder(60));
    final s = two(remaining.inSeconds.remainder(60));

    return Container(
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            blurRadius: 25,
            color: Colors.black.withOpacity(0.08),
            offset: const Offset(0, 12),
          )
        ],
      ),
      child: Column(
        children: [

          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// STATUS + TITLE ROW
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    /// LEFT CONTENT
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          /// STATUS TAG
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              widget.serviceStatus ?? "CONFIRMED",
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFFF8A00),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          /// TITLE
                          Text(
                            widget.serviceName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 8),

                          /// TAGS
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: (widget.tags as List<dynamic>? ?? [])
                                .map((tag) => _buildTag(tag.toString()))
                                .toList(),
                          ),
                        ],
                      ),
                    ),

                    /// OPTIONAL RIGHT ICON / STATUS DOT
                    const Icon(Icons.more_vert, color: Colors.grey),
                  ],
                ),

                const SizedBox(height: 12),

                /// 🔥 SOLID DIVIDER (IMPORTANT)
                Container(
                  height: 1,
                  color: Color(0xFFE5E7EB),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// ⏱ TIMER HEADER
                const Row(
                  children: [
                    Icon(Icons.access_time,
                        size: 16, color: Color(0xFFFF8A00)),
                    SizedBox(width: 6),
                    Text(
                      "Starts in",
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                /// 🔥 TRUE FULL WIDTH TIMER
                Row(
                  children: [
                    Expanded(child: _timeBox(h, "HRS")),
                    const SizedBox(width: 6),
                    Expanded(child: _timeBox(m, "MINS")),
                    const SizedBox(width: 6),
                    Expanded(child: _timeBox(s, "SECS")),
                  ],
                ),

                const SizedBox(height: 14),
                const DashedLine(),
                const SizedBox(height: 14),

                /// FOOTER BUTTON
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  BookingDetailsPage(
                                    bookingId: widget.bookingId,
                                  ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.navigation,
                            color: Colors.white, size: 18),
                        label: const Text(
                          "Get Directions",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF8A00),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.25),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          color: Colors.white.withOpacity(0.9),
        ),
      ),
    );
  }

  Widget _glassTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: const TextStyle(color: Colors.white, fontSize: 11)),
    );
  }

  Widget _timeBox(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(value,
              style:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Text(label,
              style:
              const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _colon() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Text(":", style: TextStyle(fontSize: 16)),
    );
  }
}

class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height - 40);

    path.quadraticBezierTo(
      size.width * 0.5,
      size.height,
      size.width,
      size.height - 40,
    );

    path.lineTo(size.width, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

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