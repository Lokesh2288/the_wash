import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AgentDetailsPage extends StatelessWidget {
  final Map<String, dynamic> agent;

  const AgentDetailsPage({super.key, required this.agent});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SingleChildScrollView(
        child: Column(
          children: [

            /// 🔹 HEADER (GREEN GRADIENT)
            Container(
              height: 220,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1FAF8B), Color(0xFF3EB489)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Stack(
                children: [

                  /// BACK BUTTON
                  Positioned(
                    top: 40,
                    left: 16,
                    child: CircleAvatar(
                      backgroundColor: Colors.white24,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),

                  /// FAVORITE BUTTON
                  Positioned(
                    top: 40,
                    right: 16,
                    child: CircleAvatar(
                      backgroundColor: Colors.white24,
                      child: Icon(Icons.favorite_border, color: Colors.white),
                    ),
                  ),

                  /// PROFILE IMAGE
                  Positioned(
                    bottom: -40,
                    left: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 45,
                        backgroundImage: NetworkImage(agent['image']),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 50),

            /// 🔹 NAME + ROLE
            Text(
              agent['name'],
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w500,
              ),
            ),

            Text(
              agent['role'] ?? "Professional",
              style: const TextStyle(color: Colors.black54),
            ),

            const SizedBox(height: 20),

            /// 🔹 STATS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statBox("1240", "Work Done"),
                _statBox("4.9", "Total Rating"),
                _statBox("2hr", "Avg. Job"),
              ],
            ),

            const SizedBox(height: 20),

            /// 🔹 ABOUT
            _sectionTitle("About Tasker"),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                agent['about'] ?? "",
                style: const TextStyle(color: Colors.black54),
              ),
            ),

            const SizedBox(height: 20),

            /// 🔹 PAST WORK
            _sectionTitle("Past Work Done", action: "View All"),
            SizedBox(
              height: 90,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 5,
                itemBuilder: (_, i) {
                  return Container(
                    margin: const EdgeInsets.only(left: 16),
                    width: 90,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      image: DecorationImage(
                        image: NetworkImage(agent['workImages'][i]),
                        fit: BoxFit.cover,
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            /// 🔹 REVIEWS SECTION
            _sectionTitle("Review", action: "View All"),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('reviews')
                  .where('agentId', isEqualTo: agent['id'])
                  .orderBy('updatedAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final reviews = snapshot.data!.docs;

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: reviews.length,
                  itemBuilder: (_, i) {
                    final review =
                    reviews[i].data() as Map<String, dynamic>;

                    return _reviewCard(review);
                  },
                );
              },
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

Widget _reviewCard(Map<String, dynamic> review) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        /// ⭐ RATING + MENU
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [

            Row(
              children: List.generate(5, (index) {
                return Icon(
                  index < (review['rating'] ?? 0)
                      ? Icons.star
                      : Icons.star_border,
                  color: Colors.orange,
                  size: 18,
                );
              }),
            ),

            const Icon(Icons.more_vert, size: 18),
          ],
        ),

        const SizedBox(height: 8),

        /// REVIEW TEXT
        Text(
          review['review'] ?? "",
          style: const TextStyle(fontSize: 13),
        ),

        const SizedBox(height: 10),

        /// SUBMITTED TEXT
        Text(
          "Review Submitted by ${review['userName']} on ${_formatDateTime(
              review['updatedAt'])}",
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black45,
          ),
        ),

        const SizedBox(height: 6),

        /// LOCATION
        Row(
          children: [
            const Icon(Icons.location_on, size: 12, color: Colors.black45),
            const SizedBox(width: 4),
            Text(
              review['location'] ?? "India",
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black45,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _statBox(String value, String label) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    decoration: BoxDecoration(
      color: const Color(0xFFF3E5D8),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}

Widget _sectionTitle(String title, {String? action}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w500)),
        if (action != null)
          Text(action, style: const TextStyle(color: Colors.black54)),
      ],
    ),
  );
}

String _formatDateTime(dynamic rawDate) {
  if (rawDate == null) return "";
  DateTime? dt;
  if (rawDate is Timestamp) {
    dt = rawDate.toDate();
  } else if (rawDate is DateTime) {
    dt = rawDate;
  } else if (rawDate is String) {
    dt = DateTime.tryParse(rawDate);
  } else if (rawDate is int) {
    dt = DateTime.fromMillisecondsSinceEpoch(rawDate);
  }
  if (dt == null) return "";
  return DateFormat("dd MMM yyyy, hh:mm a").format(dt);
}