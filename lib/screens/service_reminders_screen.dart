import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/service_reminder_bottomsheet.dart';
import '../widgets/service_selection_sheet.dart';
import 'service_detail_page.dart';

class ServiceRemindersScreen extends StatelessWidget {
  const ServiceRemindersScreen({super.key});

  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _bgCanvas = Color(0xFFF4F5F7);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF6B7280);
  static const Color _hairline = Color(0xFFE5E7EB);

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

    // 1. Enabled reminders first; disabled/paused reminders always at the end
    if (enabledA != enabledB) {
      return enabledA ? -1 : 1;
    }

    // 2. For enabled reminders, sort ascending by nextReminderDate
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

    // 3. Tie-breaker: ascending by service title, then createdAt ascending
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
            20,
            20,
            MediaQuery
                .of(optionsContext)
                .padding
                .bottom + 18,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Reminder Actions",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _inkPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: _hairline),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.tune_rounded,
                        color: _inkPrimary,
                      ),
                      title: const Text(
                        "Re-schedule",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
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
                    const Divider(height: 1, color: _hairline),
                    ListTile(
                      leading: const Icon(
                        Icons.arrow_forward_rounded,
                        color: _primaryOrange,
                      ),
                      title: const Text(
                        "Book Now",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _primaryOrange,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: _primaryOrange,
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
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _inkPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Service Reminders",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _inkPrimary,
            letterSpacing: -0.2,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: _hairline,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _primaryOrange,
        foregroundColor: Colors.white,
        elevation: 2,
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
                color: _primaryOrange,
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _emptyState();
          }

          final reminders = List<QueryDocumentSnapshot>.from(
              snapshot.data!.docs)
            ..sort(_compareRemindersAscending);

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
            itemCount: reminders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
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
                ["lastServiceDate", "lastCompletedDate", "previousDate"],
              );

              final resolvedData = _getServiceIconAndTitle(
                data["serviceId"] as String?,
                data["serviceName"] as String?,
              );

              return _CompactScheduleTile(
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
                    backgroundColor: _inkPrimary,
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
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _hairline),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_available_outlined,
                size: 36,
                color: _inkSecondary,
              ),
              SizedBox(height: 12),
              Text(
                "No Active Reminders",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _inkPrimary,
                ),
              ),
              SizedBox(height: 6),
              Text(
                "Keep your home clean by scheduling your routine updates here.",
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

class _CompactScheduleTile extends StatelessWidget {
  const _CompactScheduleTile({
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

  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF6B7280);
  static const Color _hairline = Color(0xFFE5E7EB);
  static const Color _disabledBg = Color(0xFFF9FAFB);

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
    if (!isEnabled) return "DISABLED";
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

    final statusColor = !isEnabled
        ? _inkSecondary
        : isOverdue
        ? const Color(0xFFDC2626)
        : _primaryOrange;

    return Opacity(
      opacity: isEnabled ? 1.0 : 0.68,
      child: Material(
        color: isEnabled ? Colors.white : _disabledBg,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// TOP ROW: ICON, TITLE + STATUS BELOW TITLE, PRICE, OPTIONS
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 45,
                      width: 45,
                      child: Image.asset(
                        iconPath,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                        const Icon(
                          Icons.build_circle_outlined,
                          size: 19,
                          color: _inkSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            serviceTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: _inkPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              _statusBadgeText(diffDays),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (price != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        "$price",
                        key: const ValueKey('price_tag'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _inkPrimary,
                        ),
                      ),
                    ],
                    IconButton(
                      onPressed: onOptionsTap,
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        size: 19,
                        color: _inkSecondary,
                      ),
                      splashRadius: 18,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(height: 1, color: _hairline),
                ),

                /// COMPACT SCHEDULE & DATE ROW
                Row(
                  children: [
                    Expanded(
                      child: _CompactDateField(
                        label: "SCHEDULED FOR",
                        value: !isEnabled
                            ? "Disabled"
                            : nextDate != null
                            ? DateFormat("dd MMM yyyy").format(nextDate!)
                            : "—",
                        valueColor: isEnabled && isOverdue
                            ? const Color(0xFFDC2626)
                            : _inkPrimary,
                      ),
                    ),
                    Expanded(
                      child: _CompactDateField(
                        label: "REPEAT CYCLE",
                        value: !isEnabled
                            ? "Paused"
                            : months == 1
                            ? "Every 1 Month"
                            : "Every $months Months",
                        valueColor: _inkPrimary,
                      ),
                    ),
                    if (lastDate != null)
                      Expanded(
                        child: _CompactDateField(
                          label: "LAST DONE",
                          value: DateFormat("dd MMM yy").format(lastDate!),
                          valueColor: _inkSecondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactDateField extends StatelessWidget {
  const _CompactDateField({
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
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.35,
            color: Color(0xFF9CA3AF),
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}