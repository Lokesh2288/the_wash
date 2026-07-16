import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/review_bottom_sheet.dart';
import '../screens/full_screen_tracking_page.dart';
import '../screens/booking_details_page.dart';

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
      case "payment":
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
      case "payment":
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
      case "assigned":
        return "assets/images/assigned.png";
      case "on_the_way":
        return "assets/images/on_the_way.png";
      case "at_location":
        return "assets/images/ask_for_service_otp.png";
      case "in_progress":
        return "assets/images/in_progress.png";
      case "payment":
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
    // Check seconds instead of minutes so 59 seconds doesn't round down to 0
    if (remaining.inSeconds <= 0) {
      return "Arriving now";
    }

    if (remaining.inHours > 0) {
      int mins = remaining.inMinutes % 60;
      return "Arriving in ${remaining.inHours}h ${mins}m";
    }

    // If it's less than a minute but more than 0 seconds, say "Less than a minute"
    if (remaining.inMinutes < 1) {
      return "Arriving in < 1 min";
    }

    return "Arriving in ${remaining.inMinutes} mins";
  }

  @override
  Widget build(BuildContext context) {
    final steps = [
      "Pending",
      "Assigned",
      "Working",
      "Payment",
      "Completed"
    ];

    int currentStep;

    switch (widget.status) {
      case "pending":
        currentStep = 1;
        break;
      case "assigned":
      case "on_the_way":
      case "at_location":
        currentStep = 2;
        break;
      case "in_progress":
        currentStep = 3;
        break;
      case "payment":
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
              child: Image.asset(
                getStatusImage(),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.image_not_supported, size: 40);
                },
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
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A1A),
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subTitle,
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 14,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    /// ETA BADGE (Shown on top-right dynamically)
                    if (widget.status == "at_location" ||
                        widget.status == "on_the_way") ...[
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: remaining.inMinutes <= 0
                              ? Colors.green.shade50
                              : const Color(0xFFFF8A00).withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (remaining.inMinutes <= 0)
                              Container(
                                margin: const EdgeInsets.only(right: 6),
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            Text(
                              etaText,
                              style: TextStyle(
                                color: remaining.inMinutes <= 0
                                    ? Colors.green.shade700
                                    : const Color(0xFFFF8A00),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 24),

                /// STEPPER (OLD STYLE - Kept Exactly Same)
                if (widget.status != "cancelled")
                  SizedBox(
                    height: 80,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final stepWidth = constraints.maxWidth / steps.length;

                        return Stack(
                          alignment: Alignment.center,
                          children: [

                            /// BACK LINE
                            Positioned(
                              left: stepWidth / 2,
                              right: stepWidth / 2,
                              top: 18,
                              child: Container(
                                height: 2,
                                color: Colors.grey.shade300,
                              ),
                            ),

                            /// ACTIVE LINE
                            Positioned(
                              left: stepWidth / 2,
                              top: 18,
                              width: stepWidth *
                                  (currentStep.clamp(0, steps.length - 1)),
                              child: Container(
                                height: 2,
                                color: const Color(0xFFFF8A00),
                              ),
                            ),

                            /// STEPS
                            Row(
                              children: List.generate(steps.length, (index) {
                                bool isCompleted = index < currentStep;
                                bool isActive = index == currentStep;

                                return SizedBox(
                                  width: stepWidth,
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: (isCompleted || isActive)
                                              ? const Color(0xFFFF8A00)
                                              : Colors.grey.shade300,
                                        ),
                                        child: Icon(
                                          isCompleted
                                              ? Icons.check
                                              : isActive
                                              ? Icons.radio_button_checked
                                              : Icons.circle,
                                          color: Colors.white,
                                          size: isCompleted ? 18 : 10,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        steps[index],
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: isActive
                                              ? FontWeight.bold
                                              : FontWeight.normal,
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

                /// 🔥 UPDATED ACTION BUTTONS PLACEMENT

                /// 📍 TRACK LIVE LOCATION BUTTON (Full Width & Balanced Styling)
                if (widget.status == "on_the_way") ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF8A00),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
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
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: const Text(
                        "Track Live Location",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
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