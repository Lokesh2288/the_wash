import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../widgets/service_reminder_bottomsheet.dart';
import 'service_detail_page.dart';

class ServiceRemindersScreen extends StatelessWidget {
  const ServiceRemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      // Smooth slate-grey tint background
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Service Reminders",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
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
                strokeWidth: 2,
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
            padding: const EdgeInsets.all(16),
            itemCount: reminders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final doc = reminders[index];
              final data = doc.data() as Map<String, dynamic>;
              final isEnabled = data["isEnabled"] == true;
              final intervalDays = data["intervalDays"] ?? 180;
              final nextDate = (data["nextReminderDate"] as Timestamp?)
                  ?.toDate();

              return ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- ROW 1: TITLE & PRICE SPLIT ---
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                data["serviceName"] ?? "Unknown Service",
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF111827),
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            if (data["price"] != null)
                              Text(
                                "${data["price"]}",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: isEnabled
                                      ? const Color(0xFFFF8A00)
                                      : const Color(0xFF6B7280),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),

                        // --- ROW 2: SUBTITLE INTERVAL BADGE ---
                        Text(
                          isEnabled ? "Scheduled every ${intervalDays ~/
                              30} months" : "Reminder paused",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isEnabled
                                ? const Color(0xFF4B5563)
                                : const Color(0xFF9CA3AF),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // --- ROW 3: REIMAGINED TIMELINE BLOCK ---
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              // Unique Calendar Date Display
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isEnabled
                                      ? const Color(0xFF111827)
                                      : const Color(0xFFE5E7EB),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  nextDate != null ? DateFormat("MMM dd")
                                      .format(nextDate)
                                      .toUpperCase() : "N/A",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isEnabled
                                        ? Colors.white
                                        : const Color(0xFF6B7280),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "TARGET DATE",
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF9CA3AF),
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      nextDate != null
                                          ? DateFormat("yyyy (Auto-renew)")
                                          .format(nextDate)
                                          : "No schedule set",
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF374151),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // --- ROW 4: MINI FLAT BUTTONS ---
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => _showManageSheet(context, data, doc),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.tune_rounded,
                                  // Minimal settings icon instead of big text button
                                  size: 18,
                                  color: Color(0xFF374151),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: InkWell(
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
                                child: Container(
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isEnabled
                                        ? const Color(0xFFFF8A00)
                                        : const Color(0xFF374151),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    "Book Appointment",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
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
                        borderRadius: BorderRadius.circular(8)),
                    content: Text(
                      isEnabled
                          ? "Settings updated successfully"
                          : "Reminder deactivated",
                      style: const TextStyle(color: Colors.white),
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
            const Text(
              "No Active Reminders",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Keep your vehicle healthy by scheduling your routine updates here.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}