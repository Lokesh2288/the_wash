import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ReviewBottomSheet {
  static Future<void> show(BuildContext context, {
    required String bookingId,
    required Map<String, dynamic> bookingData,
    // required String agentId,
    String? agentId,
    Map<String, dynamic>? existingReview,
    String? reviewId,
  }) async {
    double rating = existingReview?['rating']?.toDouble() ?? 5;

    final TextEditingController reviewController = TextEditingController(
      text: existingReview?['review'] ?? "",
    );

    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery
                    .of(context)
                    .viewInsets
                    .bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),

                    Container(
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            reviewId != null
                                ? "Update Your Review"
                                : "Rate Your Experience",
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            "Your feedback helps us maintain professional quality for ${bookingData['serviceName'] ??
                                'this service'}.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              height: 1.3,
                            ),
                          ),

                          const SizedBox(height: 28),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (index) {
                              bool selected = index < rating;

                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    rating = index + 1.0;
                                  });
                                },
                                child: Padding(
                                  padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(
                                    selected
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: selected
                                        ? const Color(0xFFFFB000)
                                        : Colors.grey.shade300,
                                    size: 42,
                                  ),
                                ),
                              );
                            }),
                          ),

                          const SizedBox(height: 28),

                          TextField(
                            controller: reviewController,
                            maxLines: 4,
                            maxLength: 300,
                            style: const TextStyle(
                              fontSize: 15,
                              color: Color(0xFF1A1A1A),
                            ),
                            decoration: InputDecoration(
                              hintText:
                              "Tell us what you liked or how they can improve...",
                              hintStyle: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 14,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF8F9FA),
                              counterText: "",
                              contentPadding: const EdgeInsets.all(16),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade200,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: Color(0xFF007AFF),
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: const Color(0xFFFF8A00),
                                disabledBackgroundColor:
                                Colors.grey.shade300,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              onPressed: isLoading
                                  ? null
                                  : () async {
                                setState(() {
                                  isLoading = true;
                                });

                                try {
                                  if (reviewId != null) {
                                    double oldRating =
                                        existingReview?['rating']
                                            ?.toDouble() ??
                                            0;

                                    await FirebaseFirestore.instance
                                        .collection('reviews')
                                        .doc(reviewId)
                                        .update({
                                      "rating": rating,
                                      "review": reviewController.text.trim(),
                                      "wouldRecommend": rating >= 4,
                                      "updatedAt": FieldValue.serverTimestamp(),
                                    });

                                    if (agentId != null && agentId.isNotEmpty) {
                                      await updateAgentRating(
                                        agentId: agentId,
                                        newRating: rating,
                                        oldRating: oldRating,
                                      );
                                    }

                                    await updateServiceRating(
                                      serviceId: bookingData["serviceId"],
                                    );
                                  } else {
                                    // Get user details
                                    final userDoc = await FirebaseFirestore
                                        .instance
                                        .collection("users")
                                        .doc(bookingData["userId"])
                                        .get();

                                    final userData = userDoc.data() ?? {};

                                    // Get agent details
                                    Map<String, dynamic> agentData = {};

                                    if (agentId != null && agentId.isNotEmpty) {
                                      final agentDoc = await FirebaseFirestore
                                          .instance
                                          .collection("agents")
                                          .doc(agentId)
                                          .get();

                                      agentData = agentDoc.data() ?? {};
                                    }

                                    await FirebaseFirestore.instance
                                        .collection('reviews')
                                        .add({
                                      /// Booking
                                      "bookingId": bookingId,

                                      /// User
                                      "userId": bookingData["userId"],
                                      "userName": userData["name"] ?? "",
                                      "userPhoto": userData["profileImage"] ??
                                          "",

                                      /// Agent
                                      "agentId": agentId,
                                      "agentName": agentData["name"] ?? "",
                                      "agentPhoto": agentData["photo"] ?? "",

                                      /// Service
                                      "serviceId": bookingData["serviceId"],
                                      "serviceName": bookingData["serviceName"],
                                      "packageName": bookingData["packageName"],

                                      /// Review
                                      "rating": rating,
                                      "review": reviewController.text.trim(),
                                      "wouldRecommend": rating >= 4,

                                      /// Status
                                      "isVerifiedBooking": true,
                                      "isApproved": true,
                                      "isHidden": false,
                                      "featured": false,

                                      /// Analytics
                                      "likes": 0,

                                      /// Dates
                                      "createdAt": FieldValue.serverTimestamp(),
                                      "updatedAt": FieldValue.serverTimestamp(),
                                    });

                                    await FirebaseFirestore.instance
                                        .collection('bookings')
                                        .doc(bookingId)
                                        .update({
                                      "isReviewed": true,
                                    });

                                    if (agentId != null && agentId.isNotEmpty) {
                                      await updateAgentRating(
                                        agentId: agentId,
                                        newRating: rating,
                                      );
                                    }

                                    await updateServiceRating(
                                      serviceId: bookingData["serviceId"],
                                    );
                                  }

                                  if (context.mounted) {
                                    Navigator.pop(context);

                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      SnackBar(
                                        behavior:
                                        SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(12),
                                        ),
                                        backgroundColor:
                                        const Color(0xFF1A1A1A),
                                        content: Text(
                                          reviewId != null
                                              ? "Review updated successfully"
                                              : "Thanks for your feedback!",
                                        ),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  setState(() {
                                    isLoading = false;
                                  });

                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      SnackBar(
                                        behavior:
                                        SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(12),
                                        ),
                                        backgroundColor: Colors.red,
                                        content: Text(e.toString()),
                                      ),
                                    );
                                  }
                                }
                              },
                              child: isLoading
                                  ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                                  : Text(
                                reviewId != null
                                    ? "Update Review"
                                    : "Submit Feedback",
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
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
            );
          },
        );
      },
    );
  }

  static Future<void> updateAgentRating({
    // required String agentId,
    String? agentId,
    required double newRating,
    double? oldRating,
  }) async {
    if (agentId == null || agentId.isEmpty) return;
    try {
      final agentRef =
      FirebaseFirestore.instance.collection('agents').doc(agentId);

      final doc = await agentRef.get();

      if (!doc.exists) return;

      final data = doc.data()!;

      double ratingSum = (data['ratingSum'] ?? 0).toDouble();
      int totalReviews = (data['totalReviews'] ?? 0);

      if (oldRating != null) {
        ratingSum = ratingSum - oldRating + newRating;
      } else {
        ratingSum += newRating;
        totalReviews++;
      }

      double avgRating =
      totalReviews == 0 ? 0 : ratingSum / totalReviews;

      await agentRef.update({
        "ratingSum": ratingSum,
        "totalReviews": totalReviews,
        "rating": double.parse(avgRating.toStringAsFixed(1)),
      });
    } catch (e) {
      debugPrint("Rating update error: $e");
    }
  }

  static Future<void> updateServiceRating({
    required String serviceId,
  }) async {
    try {
      final reviews = await FirebaseFirestore.instance
          .collection("reviews")
          .where("serviceId", isEqualTo: serviceId)
          .where("isApproved", isEqualTo: true)
          .where("isHidden", isEqualTo: false)
          .get();

      double total = 0;

      for (final doc in reviews.docs) {
        total += (doc["rating"] as num).toDouble();
      }

      final average =
      reviews.docs.isEmpty ? 0 : total / reviews.docs.length;

      await FirebaseFirestore.instance
          .collection("services")
          .doc(serviceId)
          .update({
        "rating": double.parse(average.toStringAsFixed(1)),
        "totalReviews": reviews.docs.length,
      });
    } catch (e) {
      debugPrint("Service rating update error: $e");
    }
  }
}