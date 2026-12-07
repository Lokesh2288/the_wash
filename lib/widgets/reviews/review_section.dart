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

  static const Color _orange = Color(0xFFFF8A00);
  static const Color _navy = Color(0xFF252D3A);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('serviceId', isEqualTo: widget.serviceId)
          .where('isApproved', isEqualTo: true)
          .where('isHidden', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return _emptyReview(context);

        var totalRating = 0.0;
        var five = 0;
        var four = 0;
        var three = 0;
        var two = 0;
        var one = 0;

        for (final doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          final value = data['rating'];
          final rating = value is num ? value.toInt() : 0;
          totalRating += rating;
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

        final average = totalRating / docs.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Customer Reviews (${docs.length})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: _navy,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.onWriteReview,
                  icon: const Icon(
                    Icons.edit_calendar_outlined,
                    size: 16,
                    color: _orange,
                  ),
                  label: const Text(
                    'Write a Review',
                    style: TextStyle(
                      color: _orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      Text(
                        'Overall Rating',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        average.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 44,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          5,
                              (index) =>
                              Icon(
                                Icons.star_rounded,
                                size: 17,
                                color: index < average.round()
                                    ? const Color(0xFFFFB224)
                                    : Colors.grey.shade300,
                              ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Based on ${docs.length} reviews',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 112,
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: Colors.grey.shade200,
                ),
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      _ratingBar('Excellent', five, docs.length),
                      const SizedBox(height: 9),
                      _ratingBar('Good', four, docs.length),
                      const SizedBox(height: 9),
                      _ratingBar('Average', three, docs.length),
                      const SizedBox(height: 9),
                      _ratingBar('Poor', one + two, docs.length),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const _DashedLine(),
            // const SizedBox(height: 14),
            ListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: visibleReviews.clamp(0, docs.length),
              itemBuilder: (_, index) => ReviewCard(review: docs[index]),
            ),
            if (docs.length > 5 && visibleReviews < docs.length)
              Center(
                child: TextButton(
                  onPressed: () =>
                      setState(() {
                        visibleReviews =
                            (visibleReviews + 5).clamp(0, docs.length);
                      }),
                  child: const Text(
                    'Show More Reviews',
                    style: TextStyle(
                      color: _orange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            if (docs.length > 5 && visibleReviews >= docs.length)
              Center(
                child: TextButton(
                  onPressed: () => setState(() => visibleReviews = 5),
                  child: const Text(
                    'Show Less',
                    style: TextStyle(
                      color: _orange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _ratingBar(String title, int value, int total) {
    final percent = total == 0 ? 0.0 : value / total;
    return Row(
      children: [
        SizedBox(
          width: 57,
          child: Text(
            title,
            style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: percent),
              duration: const Duration(milliseconds: 700),
              builder: (_, animatedValue, __) =>
                  LinearProgressIndicator(
                    value: animatedValue,
                    minHeight: 6,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF17A34A)),
                  ),
            ),
          ),
        ),
        const SizedBox(width: 7),
        SizedBox(
          width: 30,
          child: Text(
            '${(percent * 100).toStringAsFixed(0)}%',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 10.5,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyReview(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 44,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No reviews yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Be the first to share your experience.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: widget.onWriteReview,
            icon: const Icon(Icons.edit_calendar_outlined,
                size: 16, color: _orange),
            label: const Text(
              'Write a review',
              style: TextStyle(
                color: _orange,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: TextButton.styleFrom(
              backgroundColor: _orange.withOpacity(0.08),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: List.generate(
            (constraints.maxWidth / 8).floor(),
                (_) =>
                Container(
                  width: 4,
                  height: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  color: Colors.grey.shade300,
                ),
          ),
        );
      },
    );
  }
}
