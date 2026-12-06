import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/review_bottom_sheet.dart';
import '../screens/full_screen_tracking_page.dart';
import '../screens/booking_details_page.dart';

/// Compact dashed separator used between the tracking action and stepper.
class DashedLine extends StatelessWidget {
  const DashedLine({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dashCount = (constraints.maxWidth / 8).floor();
        return Row(
          children: List.generate(
            dashCount,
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

class BookingStatusCard extends StatefulWidget {
  final String status;
  final String otp;
  final DateTime arrivalTime;
  final String agentId;
  final double userLat;
  final double userLng;
  final Map<String, dynamic>? agentData;
  final Map<String, dynamic> data;
  final String bookingId;
  final Widget? topWidget;

  const BookingStatusCard({
    super.key,
    required this.status,
    required this.otp,
    required this.arrivalTime,
    required this.agentId,
    required this.userLat,
    required this.userLng,
    required this.data,
    required this.bookingId,
    this.agentData,
    this.topWidget,
  });

  @override
  State<BookingStatusCard> createState() => _BookingStatusCardState();
}

class _BookingStatusCardState extends State<BookingStatusCard> {
  Duration remaining = Duration.zero;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    updateTimer();

    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      updateTimer();
    });
  }

  void updateTimer() {
    final diff = widget.arrivalTime.difference(DateTime.now());

    setState(() {
      remaining = diff.isNegative ? Duration.zero : diff;
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  /// 🔹 TITLE
  String get title {
    switch (widget.status) {
      case "pending":
        return "Booking Received";
      case "searching_agent":
        return "Finding Your Agent";
      case "assigned":
        return "Agent Confirmed";
      case "on_the_way":
        return "Agent on the Way";
      case "at_location":
        return "Agent Arrived";
      case "in_progress":
        return "Service in Progress";
      case "payment_pending":
        return "Payment Pending";
      case "completed":
        return "Service Completed";
      default:
        return "Booking Cancelled";
    }
  }

  /// 🔹 SUBTITLE
  String get subTitle {
    switch (widget.status) {
      case "pending":
        return "We are preparing to assign the best agent for you.";
      case "searching_agent":
        return "Locating the nearest professional...";
      case "assigned":
        return "A service professional has been assigned to your booking.";
      case "on_the_way":
        return "Your assigned professional is on the way to your location.";
      case "at_location":
        return "Please share the service OTP with your agent to begin.";
      case "in_progress":
        return "Sit back and relax, your service is underway.";
      case "payment_pending":
        return "Please complete your payment to finalize the booking.";
      case "completed":
        return "Thank you for choosing us! Rate your experience.";
      default:
        return "This booking is no longer active. Need help? Contact support.";
    }
  }

  String getStatusImage() {
    switch (widget.status) {
      case "pending":
        return "assets/images/pending.png";

      case "searching_agent":
        return "assets/images/pending.png";

      case "assigned":
        return "assets/images/assigned.png";

      case "on_the_way":
        return "assets/images/on_the_way.png";

      case "at_location":
        return "assets/images/ask_for_service_otp.png";

      case "in_progress":
        return "assets/images/in_progress.png";

      case "payment_pending":
        return "assets/images/payment_pending.png";

      case "completed":
        return "assets/images/completed.png";

      case "cancelled":
        return "assets/images/cancelled.png";

      default:
        return "assets/images/pending.png";
    }
  }

  String get etaText {
    if (remaining.inSeconds <= 0) {
      return "Estimated arrival time passed";
    }

    if (remaining.inHours > 0) {
      final mins = remaining.inMinutes % 60;
      return mins == 0
          ? "Arriving in ${remaining.inHours}h"
          : "Arriving in ${remaining.inHours}h ${mins}m";
    }

    if (remaining.inMinutes < 1) {
      return "Arriving in less than a minute";
    }

    return "Arriving in ${remaining.inMinutes} min";
  }

  @override
  Widget build(BuildContext context) {
    // Keep the existing horizontal stepper layout and add the travel stage.
    // The index is zero-based: 0 = Pending ... 5 = Completed.
    final steps = [
      "Pending",
      "Assigned",
      widget.status == "on_the_way"
          ? "In Transit"
          : widget.status == "at_location"
          ? "Share OTP"
          : widget.status == "cancelled"
          ? "Cancelled"
          : "In Transit",
      "Working",
      "Payment",
      "Completed",
    ];

    int currentStep;
    switch (widget.status) {
      case "pending":
      case "searching_agent":
        currentStep = 0;
        break;
      case "assigned":
        currentStep = 1;
        break;
      case "on_the_way":
      case "at_location":
        currentStep = 2;
        break;
      case "in_progress":
        currentStep = 3;
        break;
      case "payment_pending":
        currentStep = 4;
        break;
      case "completed":
        currentStep = 5;
        break;
      default:
        currentStep = 0;
    }
    final reviewStream = FirebaseFirestore.instance
        .collection('reviews')
        .where('bookingId', isEqualTo: widget.bookingId)
        .limit(1)
        .snapshots();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// 🔝 1. STATUS IMAGE (TOP - Kept Exactly Same)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 200,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    getStatusImage(),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(Icons.image_not_supported, size: 40),
                      );
                    },
                  ),

                  // ETA overlay is shown only while the agent is travelling.
                  if (widget.status == "on_the_way")
                    Positioned(
                      top: 14,
                      right: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.94),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 15,
                              color: remaining.inSeconds <= 0
                                  ? Colors.grey.shade700
                                  : const Color(0xFFFF8A00),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              etaText,
                              style: TextStyle(
                                color: remaining.inSeconds <= 0
                                    ? Colors.grey.shade800
                                    : const Color(0xFFFF8A00),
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
            ),
          ),

          /// 🔻 3. UPDATED BOTTOM CONTENT SECTION
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// 🔥 UPDATED HEADING + SUBHEADING + ETA DESIGN
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF1A1A1A),
                              letterSpacing: -0.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subTitle,
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 13,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),

                  ],
                ),

                const SizedBox(height: 24),


                /// STATUS STEPPER
                if (widget.status != "cancelled")
                  SizedBox(
                    height: 82,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final stepWidth = constraints.maxWidth / steps.length;
                        final passedColor = Colors.grey.shade800;
                        final currentColor = const Color(0xFFFF8A00);
                        final completedColor = Colors.green.shade600;
                        final inactiveColor = Colors.grey.shade300;
                        final isBookingCompleted = widget.status == "completed";

                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Inactive connector line.
                            Positioned(
                              left: stepWidth / 2,
                              right: stepWidth / 2,
                              top: 13,
                              child: Container(
                                height: 2,
                                color: inactiveColor,
                              ),
                            ),
                            // Completed connector line.
                            Positioned(
                              left: stepWidth / 2,
                              top: 13,
                              width: stepWidth * currentStep,
                              child: Container(
                                height: 2,
                                color: isBookingCompleted
                                    ? completedColor
                                    : passedColor,
                              ),
                            ),
                            Row(
                              children: List.generate(steps.length, (index) {
                                final isPassed = index < currentStep;
                                final isActive = index == currentStep &&
                                    !isBookingCompleted;
                                final isFinalCompleted = isBookingCompleted &&
                                    index <= currentStep;
                                final circleColor = isFinalCompleted
                                    ? completedColor
                                    : isPassed
                                    ? passedColor
                                    : isActive
                                    ? currentColor
                                    : inactiveColor;

                                return SizedBox(
                                  width: stepWidth,
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: circleColor,
                                        ),
                                        child: Icon(
                                          isPassed || isFinalCompleted
                                              ? Icons.check_rounded
                                              : isActive
                                              ? Icons.circle
                                              : Icons.circle,
                                          color: (isPassed ||
                                              isFinalCompleted || isActive)
                                              ? Colors.white
                                              : Colors.grey.shade500,
                                          size: (isPassed || isFinalCompleted)
                                              ? 14
                                              : 7,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        steps[index],
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        softWrap: true,
                                        style: TextStyle(
                                          fontSize: 9,
                                          height: 1.15,
                                          letterSpacing: 0,
                                          color: isFinalCompleted
                                              ? completedColor
                                              : isActive
                                              ? currentColor
                                              : isPassed
                                              ? passedColor
                                              : Colors.grey.shade500,
                                          fontWeight: isActive
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                /// 📍 LIVE TRACKING ACTION (only shown while agent is on the way)
                if (widget.status == "on_the_way") ...[
                  const SizedBox(height: 8),
                  const DashedLine(),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: Center(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFFF8A00),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          minimumSize: Size.zero,
                        ),
                        onPressed: () {
                          if (widget.agentId.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Agent not assigned yet"),
                              ),
                            );
                            return;
                          }

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  FullScreenTrackingPage(
                                    agentId: widget.agentId,
                                    agentData: widget.agentData,
                                    userLat: widget.userLat,
                                    userLng: widget.userLng,
                                    bookingData: widget.data,
                                  ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.my_location_rounded,
                          size: 17,
                        ),
                        label: const Text(
                          "Track Live Location",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                /// ⭐ RATE OR EDIT REVIEW BUTTON (Full Width - "Book Again" Removed)
                if (widget.status == "completed")
                  StreamBuilder<QuerySnapshot>(
                    stream: reviewStream,
                    builder: (context, snapshot) {
                      Map<String, dynamic>? review;
                      String? reviewId;

                      if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                        review = snapshot.data!.docs.first.data() as Map<String,
                            dynamic>;
                        reviewId = snapshot.data!.docs.first.id;
                      }

                      if (review != null) return const SizedBox.shrink();

                      return Column(
                        children: [
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                    color: Color(0xFFFF8A00), width: 1.5),
                                foregroundColor: const Color(0xFFFF8A00),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                ReviewBottomSheet.show(
                                  context,
                                  bookingId: widget.bookingId,
                                  bookingData: widget.data,
                                  agentId: widget.agentId,
                                  existingReview: review,
                                  reviewId: reviewId,
                                );
                              },
                              icon: const Icon(
                                  Icons.star_outline_rounded, size: 20),
                              label: const Text(
                                "Rate & Review Experience",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> updateAgentRating({
  required String agentId,
  required double newRating,
  double? oldRating,
}) async {
  try {
    print("🔥 Updating rating for agent: $agentId");

    final agentRef = FirebaseFirestore.instance.collection('agents').doc(
        agentId);

    final doc = await agentRef.get();

    if (!doc.exists) {
      print("❌ Agent not found");
      return;
    }

    final data = doc.data()!;

    double ratingSum = (data['ratingSum'] ?? 0).toDouble();
    int totalReviews = (data['totalReviews'] ?? 0);

    print("Old sum: $ratingSum, total: $totalReviews");

    if (oldRating != null) {
      ratingSum = ratingSum - oldRating + newRating;
    } else {
      ratingSum += newRating;
      totalReviews += 1;
    }

    double avgRating = totalReviews == 0 ? 0 : (ratingSum / totalReviews);

    print("New avg: $avgRating");

    await agentRef.update({
      "ratingSum": ratingSum,
      "totalReviews": totalReviews,
      "rating": double.parse(avgRating.toStringAsFixed(1)),
    });

    print("✅ Rating updated successfully");
  } catch (e) {
    print("❌ Rating update error: $e");
  }
}