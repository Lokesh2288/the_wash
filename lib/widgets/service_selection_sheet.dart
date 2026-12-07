import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'service_reminder_bottomsheet.dart';

class ServiceSelectionSheet extends StatelessWidget {
  final List<QueryDocumentSnapshot> services;

  const ServiceSelectionSheet({
    super.key,
    required this.services,
  });

  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _primaryOrangeBorder = Color(0xFFFFC7AD);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF4B5563);
  static const Color _hairline = Color(0xFFE5E7EB);
  static const Color _surfaceSubtle = Color(0xFFF9FAFB);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),

            /// DRAG HANDLE
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),

            /// HEADER SECTION
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (services.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _primaryOrangeSoft,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: _primaryOrangeBorder),
                            ),
                            child: const Text(
                              "STEP 1 OF 2",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: _primaryOrange,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          services.isNotEmpty
                              ? "Choose a Service"
                              : "All Reminders Active",
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: _inkPrimary,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          services.isNotEmpty
                              ? "Select a service below to configure its reminder cycle."
                              : "Every active service already has a reminder scheduled.",
                          style: const TextStyle(
                            fontSize: 13,
                            color: _inkSecondary,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: _inkPrimary,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: _surfaceSubtle,
                      side: const BorderSide(color: _hairline),
                      padding: const EdgeInsets.all(8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 20, thickness: 1, color: _hairline),

            /// POPULATED LIST STATE
            if (services.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _primaryOrangeSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _primaryOrangeBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _primaryOrange,
                          borderRadius: BorderRadius.circular(8),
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
                          "Routine maintenance extends appliance life and prevents unexpected breakdown costs.",
                          style: TextStyle(
                            fontSize: 12,
                            color: _inkPrimary,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: services.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doc = services[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final serviceName = data["name"] ?? "Home Service";

                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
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
                                        .uid}_${doc.id}",
                                  )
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
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _hairline),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                // padding: const EdgeInsets.all(8),
                                // decoration: BoxDecoration(
                                //   color: _primaryOrangeSoft,
                                //   borderRadius: BorderRadius.circular(12),
                                // ),
                                child: Image.asset(
                                  data["iconPath"] ?? "",
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) =>
                                  const Icon(
                                    Icons.cleaning_services_rounded,
                                    color: _primaryOrange,
                                    size: 22,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      serviceName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: _inkPrimary,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      "Tap to configure schedule",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _inkSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: _surfaceSubtle,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: _hairline),
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 13,
                                  color: _inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            /// RICH INFORMATIONAL EMPTY STATE
            if (services.isEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _surfaceSubtle,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _hairline),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: Color(0xFFDCFCE7),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_circle_rounded,
                              size: 30,
                              color: Color(0xFF15803D),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            "You're All Caught Up!",
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            "You have configured reminders for all available home services. We will notify you before each due date.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: _inkSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 16),

                          /// BENEFIT BULLETS
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _hairline),
                            ),
                            child: Column(
                              children: [
                                _infoRow(
                                  Icons.tune_rounded,
                                  "Manage Preferences",
                                  "Edit or pause any reminder anytime from your Service Reminders list.",
                                ),
                                const Divider(height: 18, color: _hairline),
                                _infoRow(
                                  Icons.notifications_active_outlined,
                                  "Timely Notifications",
                                  "Receive clear alerts ahead of your recommended service due date.",
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryOrange,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "Got It",
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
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
        Icon(icon, size: 19, color: _primaryOrange),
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
                  color: _inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: _inkSecondary,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}