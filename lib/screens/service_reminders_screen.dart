import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/service_reminder_bottomsheet.dart';
import '../widgets/service_selection_sheet.dart';
import 'service_detail_page.dart';

class ServiceRemindersScreen extends StatelessWidget {
  const ServiceRemindersScreen({super.key});

  /// Dynamic Asset Icon and Title Resolver
  Map<String, String> _getServiceIconAndTitle(String? serviceId,
      String? serviceName) {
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

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF1F2937),
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Service Reminders",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF424242),
        foregroundColor: const Color(0xFFFFFFFF),
        elevation: 0,
        hoverElevation: 0,
        focusElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
          side: BorderSide(
            color: const Color(0xFF1A1A1A).withOpacity(0.25),
            width: 1.5,
          ),
        ),
        onPressed: () {
          _showServiceSelection(context);
        },
        child: const Icon(
          Icons.add_rounded,
          size: 26,
          fontWeight: FontWeight.bold,
        ),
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
                color: Color(0xFFFF8A00),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _emptyState();
          }

          final reminders = snapshot.data!.docs;
          reminders.sort((a, b) {
            final aDate = (a["createdAt"] as Timestamp?)
                ?.millisecondsSinceEpoch ?? 0;
            final bDate = (b["createdAt"] as Timestamp?)
                ?.millisecondsSinceEpoch ?? 0;
            return bDate.compareTo(aDate);
          });

          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            itemCount: reminders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final doc = reminders[index];
              final data = doc.data() as Map<String, dynamic>;
              final isEnabled = data["isEnabled"] == true;
              final intervalDays = data["intervalDays"] ?? 180;
              final nextDate = (data["nextReminderDate"] as Timestamp?)
                  ?.toDate();

              // Resolve title and icon dynamically based on serviceId
              final resolvedData = _getServiceIconAndTitle(
                  data["serviceId"], data["serviceName"]);
              final String serviceTitle = resolvedData["title"]!;
              final String iconPath = resolvedData["iconPath"]!;

              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF424242).withOpacity(0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // --- Premium Rounded Icon ---
                            Container(
                              height: 48,
                              width: 48,
                              child: Image.asset(
                                iconPath,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.build_circle_outlined,
                                    color: Color(0xFF4B5563),
                                    size: 24,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 16),

                            // --- Middle Info Column ---
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    serviceTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF111827),
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 6),

                                  // --- Modern Metadata Row ---
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment: WrapCrossAlignment
                                        .center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isEnabled
                                              ? const Color(0xFFECFDF5)
                                              : const Color(0xFFF3F4F6),
                                          borderRadius: BorderRadius.circular(
                                              4),
                                        ),
                                        child: Text(
                                          isEnabled
                                              ? "Every ${intervalDays ~/
                                              30} Months"
                                              : "Paused",
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: isEnabled
                                                ? const Color(0xFF059669)
                                                : const Color(0xFF6B7280),
                                          ),
                                        ),
                                      ),
                                      if (isEnabled && nextDate != null)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.calendar_today_rounded,
                                              size: 12,
                                              color: Color(0xFF6B7280),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              DateFormat("dd MMM, yyyy").format(
                                                  nextDate),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: Color(0xFF6B7280),
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // --- Price Text ---
                            if (data["price"] != null)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                key: const ValueKey('price_tag'),
                                child: Text(
                                  "${data["price"]}",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // --- Clean Bottom Actions Strip ---
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16,
                            vertical: 12),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFFFFF),
                          border: Border(
                            top: BorderSide(
                              color: Color(0xFFF3F4F6),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            // Modern Outline Option Button
                            InkWell(
                              onTap: () => _showManageSheet(context, data, doc),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                height: 36,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(
                                    color: const Color(0xFFE5E7EB),
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: const [
                                    Icon(
                                      Icons.tune_rounded,
                                      size: 15,
                                      color: Color(0xFF424242),
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      "Re-schedule",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF424242),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(),

                            // Primary Action Button
                            InkWell(
                              onTap: () {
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
                              borderRadius: BorderRadius.circular(30),
                              child: Container(
                                height: 36,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16),
                                decoration: BoxDecoration(
                                  color: isEnabled
                                      ? const Color(0xFFFF8A00)
                                      : const Color(0xFF424242),
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Text(
                                      "Book Now",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ],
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
                    backgroundColor: const Color(0xFF111827),
                    margin: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    content: Text(
                      isEnabled
                          ? "Settings updated successfully"
                          : "Reminder deactivated",
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w500),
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
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 72,
              width: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_off_outlined,
                size: 32,
                color: Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "No Active Reminders",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Keep your home clean by scheduling your routine updates here.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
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

    final addedServiceIds = reminderSnapshot.docs
        .map((e) => e["serviceId"])
        .toSet();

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