import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'service_reminder_bottomsheet.dart';

class ServiceSelectionSheet extends StatelessWidget {
  final List<QueryDocumentSnapshot> services;

  const ServiceSelectionSheet({
    super.key,
    required this.services,
  });

  @override
  Widget build(BuildContext context) {
    const primaryOrange = Color(0xFFFF8A00);
    const titleColor = Color(0xFF0F172A);
    const subtitleColor = Color(0xFF64748B);
    const borderColor = Color(0xFFE2E8F0);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// DRAG HANDLE
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            /// HEADER SECTION
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        services.isNotEmpty
                            ? "Set Up Service Reminders"
                            : "Service Reminders Status",
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: titleColor,
                          letterSpacing: -0.4,
                        ),
                      ),
                      if (services.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        const Text(
                          "Step 1 of 2: Select an active service below to configure automated maintenance alerts.",
                          style: TextStyle(
                            fontSize: 13,
                            color: subtitleColor,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8FAFC),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: subtitleColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            /// EXPLANATORY BENEFIT BANNER (When services exist)
            if (services.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED), // Soft orange tint
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFEDD5)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: primaryOrange,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        "Regular maintenance extends appliance life and helps avoid unexpected breakdown costs.",
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9A3412),
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            /// POPULATED LIST STATE
            if (services.isNotEmpty)
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: services.length,
                  separatorBuilder: (context, index) =>
                  const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doc = services[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final serviceName = data["name"] ?? "Home Service";
                    final actionText = "Tap to set reminder schedule";

                    return Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 48,
                              height: 48,
                              color: const Color(0xFFF8FAFC),
                              child: Image.asset(
                                data["iconPath"] ?? "",
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) =>
                                const Icon(
                                  Icons.cleaning_services_rounded,
                                  color: primaryOrange,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            serviceName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              actionText,
                              style: const TextStyle(
                                fontSize: 12,
                                color: subtitleColor,
                                height: 1.3,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                          trailing: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: const Color(0xFFCBD5E1)),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 12,
                              color: titleColor,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(context);

                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              isScrollControlled: true,
                              builder: (_) {
                                return ServiceReminderBottomSheet(
                                  serviceName: serviceName,
                                  onSave: (enabled, months) async {
                                    final nextDate = DateTime.now().add(
                                      Duration(days: months * 30),
                                    );

                                    await FirebaseFirestore.instance
                                        .collection("serviceReminders")
                                        .doc(
                                        "${FirebaseAuth.instance.currentUser!
                                            .uid}_${doc.id}")
                                        .set({
                                      "userId":
                                      FirebaseAuth.instance.currentUser!.uid,
                                      "serviceId": doc.id,
                                      "serviceName": serviceName,
                                      "status": enabled ? "active" : "disabled",
                                      "isEnabled": enabled,
                                      "intervalDays": months * 30,
                                      "nextReminderDate":
                                      Timestamp.fromDate(nextDate),
                                      "notificationSent": false,
                                      "createdAt": FieldValue.serverTimestamp(),
                                      "updatedAt": FieldValue.serverTimestamp(),
                                    });
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),

            /// RICH INFORMATIONAL EMPTY STATE
            if (services.isEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: const BoxDecoration(
                        color: Color(0xFFECFDF5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        size: 32,
                        color: Color(0xFF10B981),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "All Service Reminders Active!",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "You have configured reminders for all available home services. We will notify you before the due date so you never miss a routine service.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: subtitleColor,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 20),

                    /// BENEFIT BULLETS
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        children: [
                          _infoRow(
                            Icons.tune_rounded,
                            "Manage Preferences",
                            "You can edit or disable schedules anytime under your Account Settings.",
                          ),
                          const Divider(height: 18, color: Color(0xFFF1F5F9)),
                          _infoRow(
                            Icons.notifications_active_outlined,
                            "Timely Notifications",
                            "Get clear push alerts 3 days before your recommended service due date.",
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryOrange,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "Got It",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFFFF8A00)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}