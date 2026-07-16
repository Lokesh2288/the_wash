import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'home_screen.dart';
import 'service_detail_page.dart';
import 'refer_and_earn_screen.dart';
import 'booking_details_page.dart';
import 'notification_settings_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {

  String selectedFilter = "Today";

  @override
  Widget build(BuildContext context) {
    final uid =
        FirebaseAuth.instance.currentUser!.uid;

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
          "Notifications",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),

        actions: [

          /// MARK ALL AS READ
          IconButton(

            icon: const Icon(
              Icons.done_all_rounded,
              color: Colors.black,
            ),

            onPressed: () async {
              final snapshot =
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('notifications')
                  .where('isRead', isEqualTo: false)
                  .get();

              final batch =
              FirebaseFirestore.instance.batch();

              for (var doc in snapshot.docs) {
                batch.update(doc.reference, {
                  'isRead': true,
                });
              }

              await batch.commit();
            },
          ),

          /// SETTINGS
          IconButton(

            icon: const Icon(
              Icons.settings_outlined,
              color: Colors.black,
            ),

            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                  const NotificationSettingsScreen(),
                ),
              );
            },
          ),

          const SizedBox(width: 6),
        ],
      ),

      body: Column(
        children: [

          /// FILTERS
          Container(

            height: 46,

            margin: const EdgeInsets.only(
              top: 8,
              bottom: 8,
            ),

            child: Row(

              mainAxisAlignment:
              MainAxisAlignment.center,

              children: [

                _FilterChip(
                  title: "Today",
                  selected:
                  selectedFilter == "Today",

                  onTap: () {
                    setState(() {
                      selectedFilter = "Today";
                    });
                  },
                ),

                const SizedBox(width: 10),

                _FilterChip(
                  title: "Yesterday",
                  selected:
                  selectedFilter ==
                      "Yesterday",

                  onTap: () {
                    setState(() {
                      selectedFilter =
                      "Yesterday";
                    });
                  },
                ),

                const SizedBox(width: 10),

                _FilterChip(
                  title: "Earlier",
                  selected:
                  selectedFilter ==
                      "Earlier",

                  onTap: () {
                    setState(() {
                      selectedFilter =
                      "Earlier";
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

          /// NOTIFICATIONS
          Expanded(

            child: StreamBuilder<QuerySnapshot>(

              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('notifications')
                  .orderBy(
                'createdAt',
                descending: true,
              )
                  .snapshots(),

              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child:
                    CircularProgressIndicator(),
                  );
                }

                final allDocs =
                    snapshot.data!.docs;

                final now = DateTime.now();

                final filteredDocs =
                allDocs.where((doc) {
                  final data =
                  doc.data()
                  as Map<String, dynamic>;

                  final createdAt =
                  (data['createdAt']
                  as Timestamp?)
                      ?.toDate();

                  if (createdAt == null) {
                    return false;
                  }

                  final difference =
                      now
                          .difference(createdAt)
                          .inDays;

                  if (selectedFilter ==
                      "Today") {
                    return difference == 0;
                  }

                  if (selectedFilter ==
                      "Yesterday") {
                    return difference == 1;
                  }

                  return difference >= 2;
                }).toList();

                if (filteredDocs.isEmpty) {
                  return Center(

                    child: Padding(

                      padding:
                      const EdgeInsets.symmetric(
                        horizontal: 30,
                      ),

                      child: Column(

                        mainAxisAlignment:
                        MainAxisAlignment.center,

                        children: [

                          Icon(
                            Icons.notifications_none_rounded,
                            size: 62,
                            color:
                            Colors.grey.shade400,
                          ),

                          const SizedBox(height: 16),

                          Text(

                            "Looks like there's nothing here.",

                            textAlign:
                            TextAlign.center,

                            style: TextStyle(
                              fontSize: 15,
                              color:
                              Colors.grey.shade600,
                              fontWeight:
                              FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(

                  padding: const EdgeInsets.only(
                    top: 8,
                    bottom: 20,
                  ),

                  itemCount: filteredDocs.length,

                  separatorBuilder: (_, __) {
                    return const Divider(
                      height: 1,
                      indent: 78,
                      endIndent: 18,
                      color: Color(0xFFF0F0F0),
                    );
                  },

                  itemBuilder: (context, index) {
                    final doc =
                    filteredDocs[index];

                    final data =
                    doc.data()
                    as Map<String, dynamic>;

                    final createdAt =
                    (data['createdAt']
                    as Timestamp?)
                        ?.toDate();

                    final isRead =
                        data['isRead'] ?? false;

                    return Slidable(

                      key: ValueKey(doc.id),

                      endActionPane: ActionPane(

                        motion:
                        const StretchMotion(),

                        children: [

                          /// MARK AS READ
                          if (!isRead)

                            SlidableAction(

                              onPressed: (_) async {
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(uid)
                                    .collection('notifications')
                                    .doc(doc.id)
                                    .update({
                                  "isRead": true,
                                });
                              },

                              backgroundColor:
                              const Color(0xFFEAF7EE),

                              foregroundColor:
                              Colors.green,

                              icon: Icons.done_rounded,

                              label: 'Read',
                            ),

                          /// DELETE
                          SlidableAction(

                            onPressed: (_) async {
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(uid)
                                  .collection('notifications')
                                  .doc(doc.id)
                                  .delete();
                            },

                            backgroundColor:
                            const Color(0xFFFFF1F1),

                            foregroundColor:
                            Colors.red,

                            icon: Icons.delete_outline,

                            label: 'Delete',
                          ),
                        ],
                      ),

                      child: InkWell(

                        onTap: () async {
                          if (!isRead) {
                            await FirebaseFirestore
                                .instance
                                .collection('users')
                                .doc(uid)
                                .collection(
                                'notifications')
                                .doc(doc.id)
                                .update({
                              "isRead": true,
                            });
                          }

                          final actionType =
                              data['actionType'] ??
                                  '';

                          final actionId =
                              data['actionId'] ?? '';

                          if (actionType ==
                              "booking_details" &&
                              actionId.isNotEmpty) {
                            Navigator.push(

                              context,

                              MaterialPageRoute(

                                builder: (_) =>
                                    BookingDetailsPage(
                                      bookingId:
                                      actionId,
                                    ),
                              ),
                            );

                            return;
                          }

                          if (
                          actionType ==
                              "service_details"
                              &&
                              actionId.isNotEmpty
                          ) {
                            Navigator.push(

                              context,

                              MaterialPageRoute(

                                builder: (_) =>
                                    ServiceDetailPage(

                                      serviceId:
                                      actionId,
                                    ),
                              ),
                            );

                            return;
                          }

                          if (actionType ==
                              "refer") {
                            final userDoc =
                            await FirebaseFirestore
                                .instance
                                .collection(
                                'users')
                                .doc(uid)
                                .get();

                            final referralCode =
                                userDoc.data()?[
                                'referralCode'] ??
                                    '';

                            Navigator.push(

                              context,

                              MaterialPageRoute(

                                builder: (_) =>
                                    ReferAndEarnScreen(
                                      referralCode:
                                      referralCode,
                                    ),
                              ),
                            );
                          }
                        },

                        child: Container(

                          color: isRead
                              ? Colors.transparent
                              : const Color(0xFFE5E4E2),

                          padding:
                          const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),

                          child: Row(

                            crossAxisAlignment:
                            CrossAxisAlignment
                                .start,

                            children: [

                              Container(

                                height: 46,
                                width: 46,

                                decoration:
                                const BoxDecoration(
                                  color:
                                  Color(0xFFF3F0FA),
                                  shape:
                                  BoxShape.circle,
                                ),

                                child: Center(

                                  child: Icon(

                                    _getIcon(
                                        data['type']),

                                    size: 22,

                                    color:
                                    const Color(
                                        0xFFFF8A00),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 14),

                              Expanded(

                                child: Column(

                                  crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start,

                                  children: [

                                    Row(

                                      crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,

                                      children: [

                                        Expanded(

                                          child: Row(

                                            children: [

                                              Expanded(

                                                child: Text(

                                                  data['title'] ?? '',

                                                  maxLines: 1,
                                                  overflow: TextOverflow
                                                      .ellipsis,

                                                  style: TextStyle(

                                                    fontSize: 15,

                                                    fontWeight: FontWeight.w500,

                                                    color: const Color(
                                                        0xFF1F1F1F),
                                                  ),
                                                ),
                                              ),
                                              if (!isRead)
                                                Container(

                                                  width: 8,
                                                  height: 8,

                                                  margin: const EdgeInsets.only(
                                                    right: 8,
                                                  ),

                                                  decoration: const BoxDecoration(
                                                    color: Color(0xFF22C55E),
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),

                                        const SizedBox(
                                            width: 10),

                                        Text(

                                          createdAt != null
                                              ? timeago.format(
                                              createdAt)
                                              : '',

                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors
                                                .grey
                                                .shade500,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                        height: 6),

                                    Text(

                                      data['body'] ?? '',

                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.45,
                                        color: Colors
                                            .grey
                                            .shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static IconData _getIcon(String type) {
    switch (type) {
      case "booking":
        return Icons.calendar_month_outlined;

      case "offer":
        return Icons.local_offer_outlined;

      case "wallet":
        return Icons.account_balance_wallet_outlined;

      case "payment":
        return Icons.payments_outlined;

      case "reminder":
        return Icons.notifications_active_outlined;

      default:
        return Icons.notifications_none_rounded;
    }
  }
}

class _FilterChip extends StatelessWidget {

  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.title,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(

      onTap: onTap,

      child: Container(

        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),

        decoration: BoxDecoration(

          color: selected
              ? const Color(0xFF1E1A23)
              : const Color(0xFFF0F0F5),

          borderRadius:
          BorderRadius.circular(20),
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