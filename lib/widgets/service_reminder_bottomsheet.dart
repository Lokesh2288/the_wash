import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ServiceReminderBottomSheet extends StatefulWidget {

  final bool isEdit;

  final bool initialEnabled;

  final int initialMonths;

  final String serviceName;

  final Future<void> Function(
      bool isEnabled,
      int months,
      ) onSave;

  const ServiceReminderBottomSheet({
    super.key,
    required this.onSave,
    required this.serviceName,
    this.isEdit = false,
    this.initialEnabled = true,
    this.initialMonths = 6,
  });

  @override
  State<ServiceReminderBottomSheet>
  createState() =>
      _ServiceReminderBottomSheetState();
}

class _ServiceReminderBottomSheetState
    extends State<ServiceReminderBottomSheet> {

  late int selectedMonths;

  late bool isEnabled;

  @override
  void initState() {
    super.initState();

    selectedMonths =
        widget.initialMonths;

    isEnabled =
        widget.initialEnabled;
  }

  @override
  Widget build(BuildContext context) {
    final nextReminder =
    DateTime.now().add(
      Duration(
        days: selectedMonths * 30,
      ),
    );

    return SafeArea(

      child: Container(

        padding:
        const EdgeInsets.fromLTRB(
          22,
          14,
          22,
          26,
        ),

        decoration: const BoxDecoration(

          color: Colors.white,

          borderRadius:
          BorderRadius.vertical(
            top: Radius.circular(30),
          ),
        ),

        child: Column(

          mainAxisSize: MainAxisSize.min,

          children: [

            /// HANDLE
            Container(

              width: 42,
              height: 5,

              decoration: BoxDecoration(

                color:
                const Color(0xFFEAEAEA),

                borderRadius:
                BorderRadius.circular(20),
              ),
            ),

            const SizedBox(height: 20),

            /// TOP BAR
            Row(
              children: [

                Container(

                  width: 54,
                  height: 54,

                  decoration: BoxDecoration(

                    color:
                    const Color(0xFFFFF4E8),

                    borderRadius:
                    BorderRadius.circular(18),
                  ),

                  child: Icon(

                    isEnabled

                        ? Icons
                        .notifications_active_rounded

                        : Icons
                        .notifications_off_rounded,

                    color:
                    const Color(0xFFFF8A00),

                    size: 28,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(

                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [

                      Text(

                        widget.isEdit

                            ? "Manage Reminder"

                            : "Service Reminder",

                        style: const TextStyle(

                          fontSize: 18,

                          fontWeight:
                          FontWeight.w700,

                          color:
                          Color(0xFF1A1A1A),
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(

                        widget.isEdit

                            ? "Update your recurring reminder settings"

                            : "Get notified when your next cleaning is due",

                        style: const TextStyle(

                          fontSize: 13,

                          height: 1.4,

                          color: Colors.grey,

                          fontWeight:
                          FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                GestureDetector(

                  onTap: () =>
                      Navigator.pop(context),

                  child: Container(

                    width: 38,
                    height: 38,

                    decoration: BoxDecoration(

                      color:
                      const Color(0xFFF7F7F7),

                      borderRadius:
                      BorderRadius.circular(12),
                    ),

                    child: const Icon(
                      Icons.close_rounded,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            /// INFO CARD
            Container(

              padding:
              const EdgeInsets.all(18),

              decoration: BoxDecoration(

                color:
                const Color(0xFFF9F9F9),

                borderRadius:
                BorderRadius.circular(22),

                border: Border.all(
                  color:
                  const Color(0xFFEDEDED),
                ),
              ),

              child: Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [

                  Expanded(
                    child: Column(

                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [

                        Text(

                          widget.isEdit

                              ? "Reminder Status"

                              : "Never miss your next cleaning",

                          style: const TextStyle(

                            fontSize: 15,

                            height: 1.4,

                            fontWeight:
                            FontWeight.w600,

                            color:
                            Color(0xFF1A1A1A),
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(

                          widget.isEdit

                              ? (
                              isEnabled

                                  ? "You'll continue receiving service reminders."

                                  : "Reminder notifications are currently paused."
                          )

                              : "We'll automatically remind you when it's time to schedule your next service.",

                          style: const TextStyle(

                            fontSize: 13,

                            height: 1.5,

                            color: Colors.grey,

                            fontWeight:
                            FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 16),

                  widget.isEdit

                      ? Switch(

                    value: isEnabled,

                    activeColor:
                    const Color(0xFFFF8A00),

                    onChanged: (value) {
                      setState(() {
                        isEnabled = value;
                      });
                    },
                  )

                      : Container(

                    width: 62,
                    height: 62,

                    decoration: BoxDecoration(

                      color: Colors.white,

                      borderRadius:
                      BorderRadius.circular(18),
                    ),

                    child: const Icon(

                      Icons.calendar_month_rounded,

                      color:
                      Color(0xFFFF8A00),

                      size: 28,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            /// TITLE
            Row(
              children: const [

                Text(

                  "Reminder Frequency",

                  style: TextStyle(

                    fontSize: 14,

                    fontWeight:
                    FontWeight.w600,

                    color:
                    Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            /// CHIPS
            Row(
              children: [

                _intervalChip(3),

                const SizedBox(width: 10),

                _intervalChip(6),

                const SizedBox(width: 10),

                _intervalChip(12),
              ],
            ),

            const SizedBox(height: 22),

            /// NEXT DATE
            if (widget.isEdit)

              Container(

                padding:
                const EdgeInsets.all(16),

                decoration: BoxDecoration(

                  color:
                  const Color(0xFFFFF7E8),

                  borderRadius:
                  BorderRadius.circular(18),
                ),

                child: Row(
                  children: [

                    const Icon(

                      Icons.schedule_rounded,

                      size: 20,

                      color:
                      Color(0xFFFF8A00),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(

                        "Next reminder on ${DateFormat("dd MMM yyyy").format(
                            nextReminder)}",

                        style: const TextStyle(

                          fontSize: 13,

                          height: 1.4,

                          fontWeight:
                          FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 18),

            /// FOOTER
            Row(
              children: const [

                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: Colors.grey,
                ),

                SizedBox(width: 8),

                Expanded(
                  child: Text(

                    "You can change or disable reminders anytime.",

                    style: TextStyle(

                      fontSize: 12,

                      color: Colors.grey,

                      fontWeight:
                      FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            /// BUTTON
            SizedBox(

              width: double.infinity,
              height: 56,

              child: ElevatedButton(

                style:
                ElevatedButton.styleFrom(

                  backgroundColor:
                  const Color(0xFFFF8A00),

                  elevation: 0,

                  shape:
                  RoundedRectangleBorder(

                    borderRadius:
                    BorderRadius.circular(30),
                  ),
                ),

                onPressed: () async {
                  await widget.onSave(
                    isEnabled,
                    selectedMonths,
                  );

                  if (!mounted) return;

                  Navigator.pop(context);
                },

                child: Row(

                  mainAxisAlignment:
                  MainAxisAlignment.center,

                  children: [

                    Icon(

                      widget.isEdit

                          ? Icons.check_rounded

                          : Icons
                          .notifications_active_rounded,

                      color: Colors.white,

                      size: 20,
                    ),

                    const SizedBox(width: 10),

                    Text(

                      widget.isEdit

                          ? "Save Changes"

                          : "Enable Reminder",

                      style: const TextStyle(

                        fontSize: 15,

                        color: Colors.white,

                        fontWeight:
                        FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intervalChip(int months) {
    final selected =
        selectedMonths == months;

    return Expanded(
      child: GestureDetector(

        onTap: () {
          setState(() {
            selectedMonths = months;
          });
        },

        child: AnimatedContainer(

          duration:
          const Duration(milliseconds: 220),

          padding:
          const EdgeInsets.symmetric(
            vertical: 14,
          ),

          decoration: BoxDecoration(

            color: selected

                ? const Color(0xFFFFF4E8)

                : const Color(0xFFF7F7F7),

            borderRadius:
            BorderRadius.circular(16),

            border: Border.all(

              color: selected

                  ? const Color(0xFFFFD6A3)

                  : const Color(0xFFEAEAEA),
            ),
          ),

          child: Column(
            children: [

              Text(

                "$months",

                style: TextStyle(

                  fontSize: 18,

                  fontWeight:
                  FontWeight.w700,

                  color: selected

                      ? const Color(0xFFFF8A00)

                      : const Color(0xFF1A1A1A),
                ),
              ),

              const SizedBox(height: 2),

              Text(

                months == 1
                    ? "Month"
                    : "Months",

                style: TextStyle(

                  fontSize: 12,

                  fontWeight:
                  FontWeight.w500,

                  color: selected

                      ? const Color(0xFFFF8A00)

                      : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}