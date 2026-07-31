import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'review_card.dart';
import '../review_bottom_sheet.dart';

class ReviewSection extends StatefulWidget {
  final String serviceId;
  final VoidCallback onWriteReview;

  const ReviewSection({
    super.key,
    required this.serviceId,
    required this.onWriteReview,
  });

  @override
  State<ReviewSection> createState() => _ReviewSectionState();
}

class _ReviewSectionState extends State<ReviewSection> {
  int visibleReviews = 5;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("reviews")
          .where("serviceId", isEqualTo: widget.serviceId)
          .where("isApproved", isEqualTo: true)
          .where("isHidden", isEqualTo: false)
          .orderBy("createdAt", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox();
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return _emptyReview(context);
        }

        double average = 0;

        int five = 0;
        int four = 0;
        int three = 0;
        int two = 0;
        int one = 0;

        for (var doc in docs) {
          final data = doc.data() as Map<String, dynamic>;

          final rating = (data["rating"] ?? 0).toInt();

          average += rating;

          switch (rating) {
            case 5:
              five++;
              break;
            case 4:
              four++;
              break;
            case 3:
              three++;
              break;
            case 2:
              two++;
              break;
            case 1:
              one++;
              break;
          }
        }

        average = average / docs.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title and Write Review Button side-by-side
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Customer Reviews (${docs.length})",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.5,
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.onWriteReview,
                  icon: const Icon(Icons.edit_calendar_outlined, size: 16,
                      color: Color(0xFFFF8A00)),
                  label: const Text(
                    "Write a Review",
                    style: TextStyle(
                      color: Color(0xFFFF8A00),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Side-by-Side Ratings View
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [

                // Left Side: Original Score Layout
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      const Text(
                        "Overall Rating",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        average.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 54,
                          height: 1,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          5,
                              (index) =>
                              Icon(
                                Icons.star_rounded,
                                size: 20,
                                color: index < average.round()
                                    ? Colors.orange
                                    : Colors.grey.shade300,
                              ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Based on ${docs.length} reviews",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                // Subtle Vertical Divider
                Container(
                  height: 110,
                  width: 1,
                  color: Colors.grey.shade200,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                ),

                // Right Side: Progress Bars
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      _ratingBar("Excellent", five, docs.length,
                          const Color(0xff17A34A)),
                      const SizedBox(height: 8),
                      _ratingBar(
                          "Good", four, docs.length, const Color(0xff17A34A)),
                      const SizedBox(height: 8),
                      _ratingBar("Average", three, docs.length,
                          const Color(0xff17A34A)),
                      const SizedBox(height: 8),
                      _ratingBar("Poor", one + two, docs.length,
                          const Color(0xff17A34A)),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
            const Divider(height: 1),
            const SizedBox(height: 8),

            // Review List
            ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: visibleReviews > docs.length
                  ? docs.length
                  : visibleReviews,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: Colors.grey.shade100),
              itemBuilder: (_, index) {
                return ReviewCard(
                  review: docs[index],
                );
              },
            ),

            if (docs.length > 5 && visibleReviews < docs.length)
              Center(
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      visibleReviews += 5;
                    });
                  },
                  child: const Text(
                    "Show More Reviews",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),

            if (docs.length > 5 && visibleReviews >= docs.length)
              Center(
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      visibleReviews = 5;
                    });
                  },
                  child: const Text("Show Less"),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _ratingBar(String title, int value, int total, Color color) {
    final percent = total == 0 ? 0.0 : value / total;

    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: percent),
              duration: const Duration(milliseconds: 800),
              builder: (_, value, __) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  backgroundColor: Colors.grey.shade100,
                  valueColor: AlwaysStoppedAnimation(color),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 32,
          child: Text(
            "${(percent * 100).toStringAsFixed(0)}%",
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyReview(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Softer, themed icon container for that premium tech look
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              // Softer edges than sharp icons
              size: 48,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 20),

          // 2. Clear, modern typography hierarchy
          const Text(
            "No reviews yet",
            style: TextStyle(
              fontSize: 18,
              // 22 is a bit too loud for modern empty states
              fontWeight: FontWeight.w600,
              // Semi-bold looks cleaner than ultra-bold
              color: Colors.black87,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Be the first to share your experience.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 20),

          // 3. Premium, low-friction Action Button (Urban Company / Swiggy style)
          TextButton.icon(
            onPressed: widget.onWriteReview,
            icon: const Icon(Icons.edit_calendar_outlined, size: 16,
                color: Color(0xFFFF8A00)),
            label: const Text(
              "Write a review",
              style: TextStyle(
                color: Color(0xFFFF8A00),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              backgroundColor: const Color(0xFFFF8A00).withOpacity(0.08),
              // Soft tint background
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                    100), // Fully pill-shaped is very modern
              ),
            ),
          ),
        ],
      ),
    );
  }
}