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
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const int _pageStep = 10;
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _bgSurface = Color(0xFFF8F9FA);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _mutedText = Color(0xFF696969);
  static const Color _borderColor = Color(0xFFE5E7EB);

  String selectedFilter = "Today";
  int _limit = _pageStep;

  void _onFilterChanged(String filter) {
    setState(() {
      selectedFilter = filter;
      _limit = _pageStep;
    });
  }

  Future<void> _confirmAndMarkAllRead(String uid) async {
    final shouldMarkRead = await showDialog<bool>(
      context: context,
      builder: (dialogContext) =>
          AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: _borderColor),
            ),
            title: const Text(
              "Mark all as read?",
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _inkDark,
              ),
            ),
            content: const Text(
              "All unread notifications will be marked as read.",
              style: TextStyle(
                fontSize: 13.5,
                color: _mutedText,
                height: 1.4,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text(
                  "Cancel",
                  style: TextStyle(
                    color: _mutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text(
                  "Mark all read",
                  style: TextStyle(
                    color: _primaryOrange,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
    );

    if (shouldMarkRead != true) return;

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .get();

    final batch = FirebaseFirestore.instance.batch();

    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {
        'isRead': true,
      });
    }

    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: _bgSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _inkDark,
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
            color: _inkDark,
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: -0.2,
          ),
        ),
        actions: [

          /// MARK ALL AS READ (WITH CONFIRMATION)
          IconButton(
            icon: const Icon(
              Icons.done_all_rounded,
              color: _inkDark,
            ),
            onPressed: () => _confirmAndMarkAllRead(uid),
          ),

          /// SETTINGS
          IconButton(
            icon: const Icon(
              Icons.settings_outlined,
              color: _inkDark,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationSettingsScreen(),
                ),
              );
            },
          ),

          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [

          /// CENTERED PILL FILTERS
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _FilterChip(
                  title: "Today",
                  selected: selectedFilter == "Today",
                  onTap: () => _onFilterChanged("Today"),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  title: "Yesterday",
                  selected: selectedFilter == "Yesterday",
                  onTap: () => _onFilterChanged("Yesterday"),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  title: "Earlier",
                  selected: selectedFilter == "Earlier",
                  onTap: () => _onFilterChanged("Earlier"),
                ),
              ],
            ),
          ),

          const Divider(
            height: 1,
            thickness: 1,
            color: _borderColor,
          ),

          /// NOTIFICATIONS (PAGINATED BY 10)
          Expanded(
            child: Builder(
              builder: (context) {
                final now = DateTime.now();
                final startOfToday = DateTime(now.year, now.month, now.day);
                final startOfYesterday =
                startOfToday.subtract(const Duration(days: 1));

                final notificationsRef = FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .collection('notifications');

                Query<Map<String, dynamic>> query = notificationsRef
                    .orderBy('createdAt', descending: true);

                // Apply the date filter on the server BEFORE limit().
                // Previously, the screen fetched the latest 10 first and
                // filtered locally. This hid Yesterday/Earlier items when
                // the newest 10 notifications were all from Today.
                if (selectedFilter == "Today") {
                  query = query.where(
                    'createdAt',
                    isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday),
                  );
                } else if (selectedFilter == "Yesterday") {
                  query = query
                      .where(
                    'createdAt',
                    isGreaterThanOrEqualTo:
                    Timestamp.fromDate(startOfYesterday),
                  )
                      .where(
                    'createdAt',
                    isLessThan: Timestamp.fromDate(startOfToday),
                  );
                } else {
                  query = query.where(
                    'createdAt',
                    isLessThan: Timestamp.fromDate(startOfYesterday),
                  );
                }

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: query.limit(_limit).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Unable to load notifications. Please check your connection and Firestore permissions.\n\n${snapshot
                                .error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _mutedText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: _primaryOrange,
                        ),
                      );
                    }

                    final fetchedDocs = snapshot.data?.docs ?? [];
                    final bool hasMoreInDb = fetchedDocs.length >= _limit;
                    final filteredDocs = fetchedDocs;

                    if (filteredDocs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                size: 62,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "Looks like there's nothing here.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: filteredDocs.length + (hasMoreInDb ? 1 : 0),
                      separatorBuilder: (_, index) {
                        if (index >= filteredDocs.length - 1) {
                          return const SizedBox(height: 12);
                        }
                        return const SizedBox(height: 10);
                      },
                      itemBuilder: (context, index) {
                        if (index == filteredDocs.length) {
                          return Center(
                            child: TextButton(
                              onPressed: () {
                                setState(() {
                                  _limit += _pageStep;
                                });
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: _primaryOrange,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                              ),
                              child: const Text(
                                "Load more",
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                  decorationColor: _primaryOrange,
                                ),
                              ),
                            ),
                          );
                        }

                        final doc = filteredDocs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final createdAt = (data['createdAt'] as Timestamp?)
                            ?.toDate();
                        final isRead = data['isRead'] ?? false;

                        return Slidable(
                          key: ValueKey(doc.id),
                          endActionPane: ActionPane(
                            motion: const StretchMotion(),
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
                                  backgroundColor: const Color(0xFFEAF7EE),
                                  foregroundColor: Colors.green,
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
                                backgroundColor: const Color(0xFFFFF1F1),
                                foregroundColor: Colors.red,
                                icon: Icons.delete_outline,
                                label: 'Delete',
                              ),
                            ],
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () async {
                              if (!isRead) {
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(uid)
                                    .collection('notifications')
                                    .doc(doc.id)
                                    .update({
                                  "isRead": true,
                                });
                              }

                              final actionType = data['actionType'] ?? '';
                              final actionId = data['actionId'] ?? '';

                              if (actionType == "booking_details" &&
                                  actionId.isNotEmpty) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        BookingDetailsPage(
                                          bookingId: actionId,
                                        ),
                                  ),
                                );
                                return;
                              }

                              if (actionType == "service_details" &&
                                  actionId.isNotEmpty) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ServiceDetailPage(
                                          serviceId: actionId,
                                        ),
                                  ),
                                );
                                return;
                              }

                              if (actionType == "refer") {
                                final userDoc = await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(uid)
                                    .get();

                                final referralCode =
                                    userDoc.data()?['referralCode'] ?? '';

                                if (!context.mounted) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ReferAndEarnScreen(
                                          referralCode: referralCode,
                                        ),
                                  ),
                                );
                              }
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isRead
                                    ? Colors.white
                                    : _primaryOrangeSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isRead
                                      ? _borderColor
                                      : _primaryOrange.withValues(alpha: 0.35),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [

                                  /// COMPACT ICON BADGE SO TITLE HAS FULL ROOM
                                  Container(
                                    height: 34,
                                    width: 34,
                                    decoration: BoxDecoration(
                                      color: isRead ? _bgSurface : Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isRead
                                            ? _borderColor
                                            : _primaryOrange.withValues(
                                            alpha: 0.25),
                                      ),
                                    ),
                                    child: Center(
                                      child: Icon(
                                        _getIcon(data['type'] ?? ''),
                                        size: 17,
                                        color: _primaryOrange,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 10),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment
                                          .start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                data['title'] ?? '',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: isRead
                                                      ? FontWeight.w600
                                                      : FontWeight.w700,
                                                  color: _inkDark,
                                                ),
                                              ),
                                            ),
                                            if (!isRead)
                                              Container(
                                                width: 7,
                                                height: 7,
                                                margin: const EdgeInsets.only(
                                                  left: 6,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: _primaryOrange,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            const SizedBox(width: 8),
                                            Text(
                                              createdAt != null
                                                  ? timeago.format(createdAt)
                                                  : '',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: _mutedText,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          data['body'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            height: 1.4,
                                            color: _mutedText,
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
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _bgSurface = Color(0xFFF8F9FA);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _borderColor = Color(0xFFE5E7EB);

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
    return ChoiceChip(
      label: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : _inkDark,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: _primaryOrange,
      backgroundColor: _bgSurface,
      side: BorderSide(
        color: selected ? _primaryOrange : _borderColor,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}