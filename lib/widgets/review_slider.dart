import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class ReviewSlider extends StatefulWidget {
  const ReviewSlider({super.key});

  @override
  State<ReviewSlider> createState() => _ReviewSliderState();
}

class _ReviewSliderState extends State<ReviewSlider> {
  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("reviews")
          .where("isApproved", isEqualTo: true)
          .where("isHidden", isEqualTo: false)
          .orderBy("featured", descending: true)
          .orderBy("createdAt", descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox(
            height: 250,
            child: Center(child: CircularProgressIndicator.adaptive()),
          );
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const SizedBox();
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CarouselSlider.builder(
              itemCount: docs.length,
              options: CarouselOptions(
                height: 240,
                viewportFraction: 0.92,
                enlargeCenterPage: true,
                enlargeStrategy: CenterPageEnlargeStrategy.zoom,
                autoPlay: true,
                autoPlayInterval: const Duration(seconds: 5),
                onPageChanged: (index, reason) {
                  setState(() => currentIndex = index);
                },
              ),
              itemBuilder: (context, index, realIndex) {
                final review = docs[index].data() as Map<String, dynamic>;
                return _reviewCard(review);
              },
            ),
            const SizedBox(height: 16),
            AnimatedSmoothIndicator(
              activeIndex: currentIndex,
              count: docs.length,
              effect: const ExpandingDotsEffect(
                dotHeight: 6,
                dotWidth: 6,
                expansionFactor: 4,
                activeDotColor: Color(0xFFFF8A00),
                dotColor: Color(0xE0E0E0FF),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _reviewCard(Map<String, dynamic> review) {
    final createdAt = (review["createdAt"] as Timestamp?)?.toDate();
    final userPhoto = review["userPhoto"]?.toString() ?? "";
    final rating = (review["rating"] ?? 5)
        .toInt(); // Cast to int for individual star rendering
    final reviewTitle = review["serviceName"] ??
        "Great and flexible"; // Fallback title string

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        // Matches the soft off-white background card fill
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: User Avatar, Name with Verified Badge, and Date
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Rounded square container for logo/avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(
                          0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: userPhoto.isNotEmpty
                      ? CachedNetworkImage(
                    imageUrl: userPhoto,
                    fit: BoxFit.cover,
                  )
                      : const Icon(
                      Icons.person_outline_rounded, color: Colors.black54,
                      size: 26),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          review["userName"] ?? "Great platform",
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified,
                          color: Color(0xFF007AFF),
                          size: 18,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      createdAt != null
                          ? DateFormat("MMMM dd, yyyy").format(createdAt)
                          : "July 18, 2024",
                      style: const TextStyle(
                        color: Colors.black54,
                        fontWeight: FontWeight.w400,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Stars Row (Draws precise number of golden stars)
          Row(
            children: List.generate(
              5,
                  (index) =>
                  Icon(
                    Icons.star_rounded,
                    color: index < rating ? const Color(0xFFFFC107) : Colors
                        .grey.shade300,
                    size: 26,
                  ),
            ),
          ),
          const SizedBox(height: 12),

          // Bold Review Title Header
          Text(
            reviewTitle,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 6),

          // Main Body Review Paragraph
          Expanded(
            child: Text(
              review["review"] ??
                  "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Donec justo ligula, dapibus at tellus id, consequat vestibulum enim. Suspendisse aliquam, erat nec sodales egestas....",
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
                height: 1.4,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Footer Action Text Link
          GestureDetector(
            onTap: () {
              // Optional read more navigation action logic goes here
            },
            child: const Text(
              "Read more",
              style: TextStyle(
                color: Color(0xFFFF8A00),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}