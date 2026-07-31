import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ReviewCard extends StatefulWidget {
  final QueryDocumentSnapshot review;

  const ReviewCard({
    super.key,
    required this.review,
  });

  @override
  State<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<ReviewCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.review.data() as Map<String, dynamic>;
    final Timestamp? ts = data["createdAt"];
    final DateTime date = ts?.toDate() ?? DateTime.now();
    final String timeAgo = _timeAgo(date);
    final double rating = ((data["rating"] ?? 0) as num).toDouble();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rounded Rectangle Avatar (Matches Image)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 46,
                  height: 46,
                  color: Colors.grey.shade200,
                  child: (data["userPhoto"] != null && data["userPhoto"] != "")
                      ? Image.network(
                    data["userPhoto"],
                    fit: BoxFit.cover,
                  )
                      : Icon(
                    Icons.person,
                    color: Colors.grey.shade400,
                    size: 24,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Name, Date, and Rating Section
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Row: Name and Date
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  data["userName"] ?? "Customer",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (data["isVerifiedBooking"] == true) ...[
                                const SizedBox(width: 6),
                                Icon(Icons.verified, size: 14,
                                    color: Colors.green.shade600),
                              ]
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeAgo,
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 2),

                    // Bottom Row: Stars and Numeric Rating
                    Row(
                      children: [
                        ...List.generate(
                          5,
                              (index) =>
                              Icon(
                                Icons.star_rounded,
                                size: 18,
                                color: index < rating
                                    ? const Color(
                                    0xFFFFB224) // Yellowish-orange star color
                                    : Colors.grey.shade300,
                              ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "(${rating.toStringAsFixed(1)})",
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          LayoutBuilder(
            builder: (context, constraints) {
              final reviewText = (data["review"] ?? "").toString();

              final style = TextStyle(
                color: Colors.grey.shade800,
                height: 1.5,
                fontSize: 14,
              );

              final textPainter = TextPainter(
                text: TextSpan(
                  text: reviewText,
                  style: style,
                ),
                maxLines: 3,
                textDirection: TextDirection.ltr,
              )
                ..layout(maxWidth: constraints.maxWidth);

              final hasOverflow = textPainter.didExceedMaxLines;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reviewText,
                    maxLines: _expanded ? null : 3,
                    overflow: _expanded
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                    style: style,
                  ),

                  if (hasOverflow)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _expanded = !_expanded;
                          });
                        },
                        child: Text(
                          _expanded ? "Read less" : "Read more",
                          style: const TextStyle(
                            color: Color(0xFFFF8A00),
                            fontSize: 13,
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
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);

    if (diff.inDays > 365) {
      return "${(diff.inDays / 365).floor()} year${(diff.inDays / 365).floor() >
          1 ? "s" : ""} ago";
    }
    if (diff.inDays > 30) {
      return "${(diff.inDays / 30).floor()} month${(diff.inDays / 30).floor() >
          1 ? "s" : ""} ago";
    }
    if (diff.inDays > 0) {
      return "${diff.inDays} day${diff.inDays > 1 ? "s" : ""} ago";
    }
    if (diff.inHours > 0) {
      return "${diff.inHours} hr ago";
    }
    if (diff.inMinutes > 0) {
      return "${diff.inMinutes} min ago";
    }

    return "Just now";
  }
}