import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/service_reminder_bottomsheet.dart';
import '../widgets/service_selection_sheet.dart';
import 'service_detail_page.dart';

class ServiceRemindersScreen extends StatelessWidget {
  const ServiceRemindersScreen({super.key});

  static const Color _darkOrange = Color(0xFFFF5E00);
  static const Color _charcoalGrey = Color(0xFF424242);
  static const Color _bgCanvas = Color(0xFFF6F7F9);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF6B7280);
  static const Color _hairline = Color(0xFFECEEF2);

  /// Dynamic Asset Icon and Title Resolver
  Map<String, String> _getServiceIconAndTitle(String? serviceId,
      String? serviceName,) {
    String serviceTitle = serviceName ?? "Service Name";
    String iconPath = "assets/images/default.jpg";

    switch (serviceId) {
      case "car_wash":
        serviceTitle = serviceName ?? "Car Wash";
        iconPath = "assets/images/icons/car_wash.png";
        break;
      case "ac_cleaning":
        serviceTitle = serviceName ?? "AC Cleaning";
        iconPath = "assets/images/icons/ac_cleaning.png";
        break;
      case "solar_cleaning":
        serviceTitle = serviceName ?? "Solar Cleaning";
        iconPath = "assets/images/icons/roofsolar_cleaning.png";
        break;
      case "pick&drop_laundry":
        serviceTitle = serviceName ?? "Laundry Service";
        iconPath = "assets/images/icons/pick&drop_laundry.png";
        break;
      case "watertank_cleaning":
        serviceTitle = serviceName ?? "Water Tank Cleaning";
        iconPath = "assets/images/icons/watertank_cleaning.png";
        break;
      default:
        serviceTitle = serviceName ?? "Service Name";
        iconPath = "assets/images/default.jpg";
    }

    return {
      "title": serviceTitle,
      "iconPath": iconPath,
    };
  }

  int _compareRemindersAscending(QueryDocumentSnapshot a,
      QueryDocumentSnapshot b,) {
    final dataA = a.data() as Map<String, dynamic>;
    final dataB = b.data() as Map<String, dynamic>;

    final bool enabledA = dataA["isEnabled"] == true;
    final bool enabledB = dataB["isEnabled"] == true;

    if (enabledA != enabledB) {
      return enabledA ? -1 : 1;
    }

    if (enabledA && enabledB) {
      final int? dateA =
          (dataA["nextReminderDate"] as Timestamp?)?.millisecondsSinceEpoch;
      final int? dateB =
          (dataB["nextReminderDate"] as Timestamp?)?.millisecondsSinceEpoch;

      if (dateA != null && dateB != null) {
        final cmp = dateA.compareTo(dateB);
        if (cmp != 0) return cmp;
      } else if (dateA != null) {
        return -1;
      } else if (dateB != null) {
        return 1;
      }
    }

    final titleA = _getServiceIconAndTitle(
      dataA["serviceId"] as String?,
      dataA["serviceName"] as String?,
    )["title"]!
        .toLowerCase();
    final titleB = _getServiceIconAndTitle(
      dataB["serviceId"] as String?,
      dataB["serviceName"] as String?,
    )["title"]!
        .toLowerCase();

    final titleCmp = titleA.compareTo(titleB);
    if (titleCmp != 0) return titleCmp;

    final createdA =
        (dataA["createdAt"] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
    final createdB =
        (dataB["createdAt"] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
    return createdA.compareTo(createdB);
  }

  DateTime? _extractOptionalDate(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
      if (value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  void _showReminderOptions(BuildContext context,
      Map<String, dynamic> data,
      QueryDocumentSnapshot doc,) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (optionsContext) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery
                .of(optionsContext)
                .padding
                .bottom + 18,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 20,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const Text(
                "Reminder Actions",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: _inkPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: _bgCanvas,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.tune_rounded,
                        color: _charcoalGrey,
                      ),
                      title: const Text(
                        "Re-schedule",
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: _inkPrimary,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: _inkSecondary,
                      ),
                      onTap: () {
                        Navigator.pop(optionsContext);
                        _showManageSheet(context, data, doc);
                      },
                    ),
                    const Divider(height: 1, indent: 52, color: _hairline),
                    ListTile(
                      leading: const Icon(
                        Icons.arrow_forward_rounded,
                        color: _darkOrange,
                      ),
                      title: const Text(
                        "Book Now",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _darkOrange,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: _darkOrange,
                      ),
                      onTap: () {
                        Navigator.pop(optionsContext);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ServiceDetailPage(
                                  serviceId: data["serviceId"],
                                ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: _bgCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 2,
        shadowColor: const Color(0x0F000000),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _charcoalGrey,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Service Reminders",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: _inkPrimary,
            letterSpacing: -0.3,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _darkOrange,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        onPressed: () => _showServiceSelection(context),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("serviceReminders")
            .where("userId", isEqualTo: userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: _charcoalGrey,
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _emptyState();
          }

          final reminders = List<QueryDocumentSnapshot>.from(
            snapshot.data!.docs,
          )
            ..sort(_compareRemindersAscending);

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
            itemCount: reminders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = reminders[index];
              final data = doc.data() as Map<String, dynamic>;
              final isEnabled = data["isEnabled"] == true;
              final intervalDays = data["intervalDays"] ?? 180;
              final months = (intervalDays is int ? intervalDays : 180) ~/ 30;
              final nextDate =
              (data["nextReminderDate"] as Timestamp?)?.toDate();
              final lastDate = _extractOptionalDate(
                data,
                [
                  "lastServiceDate",
                  "lastCompletedDate",
                  "previousDate",
                  "lastReminderDate",
                  "completedAt",
                ],
              );

              final resolvedData = _getServiceIconAndTitle(
                data["serviceId"] as String?,
                data["serviceName"] as String?,
              );

              return _ModernServiceReminderCard(
                serviceTitle: resolvedData["title"]!,
                iconPath: resolvedData["iconPath"]!,
                price: data["price"],
                isEnabled: isEnabled,
                months: months,
                nextDate: nextDate,
                lastDate: lastDate,
                onTap: () => _showReminderOptions(context, data, doc),
                onOptionsTap: () => _showReminderOptions(context, data, doc),
              );
            },
          );
        },
      ),
    );
  }

  void _showManageSheet(BuildContext context,
      Map<String, dynamic> data,
      QueryDocumentSnapshot doc,) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          ServiceReminderBottomSheet(
            isEdit: true,
            serviceName: data["serviceName"] ?? "",
            initialEnabled: data["isEnabled"] == true,
            initialMonths: (data["intervalDays"] ?? 180) ~/ 30,
            onSave: (isEnabled, months) async {
              try {
                final nextDate = DateTime.now().add(
                    Duration(days: months * 30));

                await doc.reference.update({
                  "isEnabled": isEnabled,
                  "status": isEnabled ? "active" : "disabled",
                  "intervalDays": months * 30,
                  "nextReminderDate": Timestamp.fromDate(nextDate),
                  "notificationSent": false,
                  "updatedAt": FieldValue.serverTimestamp(),
                });
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: _charcoalGrey,
                    margin: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    content: Text(
                      isEnabled
                          ? "Settings updated successfully"
                          : "Reminder deactivated",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString())),
                );
              }
            },
          ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _bgCanvas,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.event_available_rounded,
                  size: 30,
                  color: _charcoalGrey,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                "No Active Reminders",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Keep your home and appliances on schedule by adding routine service reminders.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _inkSecondary,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showServiceSelection(BuildContext context) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    final servicesSnapshot = await FirebaseFirestore.instance
        .collection("services")
        .where("isActive", isEqualTo: true)
        .get();

    final reminderSnapshot = await FirebaseFirestore.instance
        .collection("serviceReminders")
        .where("userId", isEqualTo: userId)
        .get();

    final addedServiceIds =
    reminderSnapshot.docs.map((e) => e["serviceId"]).toSet();

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          ServiceSelectionSheet(
            services: servicesSnapshot.docs
                .where((doc) => !addedServiceIds.contains(doc.id))
                .toList(),
          ),
    );
  }
}

class _ModernServiceReminderCard extends StatelessWidget {
  const _ModernServiceReminderCard({
    required this.serviceTitle,
    required this.iconPath,
    required this.price,
    required this.isEnabled,
    required this.months,
    required this.nextDate,
    required this.lastDate,
    required this.onTap,
    required this.onOptionsTap,
  });

  final String serviceTitle;
  final String iconPath;
  final dynamic price;
  final bool isEnabled;
  final int months;
  final DateTime? nextDate;
  final DateTime? lastDate;
  final VoidCallback onTap;
  final VoidCallback onOptionsTap;

  static const Color _charcoalGrey = Color(0xFF424242);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF6B7280);
  static const Color _dividerColor = Color(0xFFF1F3F6);
  static const Color _overdueRed = Color(0xFFDC2626);
  static const Color _overdueBg = Color(0xFFFEF2F2);

  int? _daysFromToday(DateTime? date) {
    if (date == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    return target
        .difference(today)
        .inDays;
  }

  String _statusBadgeText(int? diffDays) {
    if (!isEnabled) return "PAUSED";
    if (diffDays == null) return "UNSCHEDULED";
    if (diffDays < 0) return "${diffDays.abs()}D OVERDUE";
    if (diffDays == 0) return "DUE TODAY";
    if (diffDays == 1) return "DUE TOMORROW";
    if (diffDays < 30) return "IN $diffDays DAYS";
    final approxMonths = (diffDays / 30).round();
    return approxMonths == 1 ? "IN ~1 MONTH" : "IN ~$approxMonths MONTHS";
  }

  @override
  Widget build(BuildContext context) {
    final diffDays = isEnabled ? _daysFromToday(nextDate) : null;
    final isOverdue = diffDays != null && diffDays < 0;

    final Color badgeBgColor = !isEnabled
        ? const Color(0xFFF3F4F6)
        : isOverdue
        ? _overdueBg
        : const Color(0xFFF1F3F5);

    final Color badgeTextColor = !isEnabled
        ? _inkSecondary
        : isOverdue
        ? _overdueRed
        : _charcoalGrey;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isEnabled ? 1.0 : 0.72,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isEnabled ? 0.055 : 0.03),
              blurRadius: 16,
              spreadRadius: 0,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  /// TOP ROW: ICON CONTAINER, TITLE + STATUS PILL, PRICE, OPTIONS
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 48,
                        width: 48,
                        child: Image.asset(
                          iconPath,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                          const Icon(
                            Icons.home_repair_service_outlined,
                            size: 22,
                            color: _charcoalGrey,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              serviceTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: _inkPrimary,
                                letterSpacing: -0.25,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBgColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                _statusBadgeText(diffDays),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.35,
                                  color: badgeTextColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (price != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          "$price",
                          key: const ValueKey('price_tag'),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: _inkPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                      IconButton(
                        onPressed: onOptionsTap,
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          size: 20,
                          color: _charcoalGrey,
                        ),
                        splashRadius: 20,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),

                  const Padding(
                    padding: EdgeInsets.fromLTRB(0, 11, 6, 10),
                    child: Divider(
                        height: 1, thickness: 1, color: _dividerColor),
                  ),

                  /// SCHEDULE METADATA ROW (ALWAYS 3 COLUMNS)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ScheduleMetaColumn(
                            label: "NEXT SERVICE",
                            value: !isEnabled
                                ? "Paused"
                                : nextDate != null
                                ? DateFormat("dd MMM yyyy").format(nextDate!)
                                : "—",
                            valueColor: isEnabled && isOverdue
                                ? _overdueRed
                                : _inkPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ScheduleMetaColumn(
                            label: "REPEAT EVERY",
                            value: !isEnabled
                                ? "Inactive"
                                : months == 1
                                ? "1 Month"
                                : "$months Months",
                            valueColor: _charcoalGrey,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ScheduleMetaColumn(
                            label: "LAST DONE",
                            value: lastDate != null
                                ? DateFormat("dd MMM yy").format(lastDate!)
                                : "—",
                            valueColor: _inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleMetaColumn extends StatelessWidget {
  const _ScheduleMetaColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
            color: Color(0xFF9CA3AF),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}