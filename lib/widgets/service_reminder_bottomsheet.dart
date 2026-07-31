import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:numberpicker/numberpicker.dart';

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
  State<ServiceReminderBottomSheet> createState() =>
      _ServiceReminderBottomSheetState();
}

class _ServiceReminderBottomSheetState
    extends State<ServiceReminderBottomSheet> {
  late int selectedMonths;
  late bool isEnabled;
  bool isCustom = false;

  static const Color primaryAccent = Color(0xFF101010);
  static const Color brandOrange = Color(0xFFFF8A00);

  @override
  void initState() {
    super.initState();
    selectedMonths = widget.initialMonths;
    isEnabled = widget.initialEnabled;

    if (selectedMonths != 3 && selectedMonths != 6 && selectedMonths != 12) {
      isCustom = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final nextReminder = DateTime.now().add(
      Duration(days: selectedMonths * 30),
    );

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),

          /// TOP DRAG HANDLE
          Container(
            width: 46,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 18),

          /// HEADER BAR
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isEdit ? "Manage Reminder" : "Service Reminder",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: primaryAccent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isEdit
                            ? "Adjust frequency or pause notifications"
                            : widget.serviceName.isNotEmpty
                            ? "Get notified for ${widget.serviceName}"
                            : "Get notified when next cleaning is due",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.black87),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    padding: const EdgeInsets.all(8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 20, thickness: 1, color: Color(0xFFF1F1F5)),

          /// CONTENT BODY
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  /// STATUS CARD (SWITCH / INFO)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isEnabled
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_off_rounded,
                            color: isEnabled ? brandOrange : Colors.grey
                                .shade500,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.isEdit
                                    ? (isEnabled
                                    ? "Reminder Active"
                                    : "Reminder Paused")
                                    : "Automated Service Alerts",
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: primaryAccent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.isEdit
                                    ? (isEnabled
                                    ? "We'll remind you automatically when service is due."
                                    : "You won't receive upcoming alerts for this service.")
                                    : "We will send a quick nudge so you never forget to schedule.",
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.isEdit) ...[
                          const SizedBox(width: 8),
                          Switch.adaptive(
                            value: isEnabled,
                            activeColor: brandOrange,
                            onChanged: (value) {
                              setState(() {
                                isEnabled = value;
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  /// SECTION TITLE
                  Row(
                    children: const [
                      Icon(
                          Icons.repeat_rounded, size: 18, color: primaryAccent),
                      SizedBox(width: 8),
                      Text(
                        "Reminder Frequency",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: primaryAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  /// INTERVAL CHIPS & CUSTOM CHOICE
                  Row(
                    children: [
                      _intervalChip(3),
                      const SizedBox(width: 8),
                      _intervalChip(6),
                      const SizedBox(width: 8),
                      _intervalChip(12),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              isCustom = true;
                              if (selectedMonths == 3 ||
                                  selectedMonths == 6 ||
                                  selectedMonths == 12) {
                                selectedMonths = 4;
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            height: 64,
                            decoration: BoxDecoration(
                              color: isCustom
                                  ? brandOrange.withOpacity(0.08)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCustom ? brandOrange : Colors.grey
                                    .shade300,
                                width: isCustom ? 1.8 : 1.0,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 18,
                                  color: isCustom ? brandOrange : Colors.grey
                                      .shade700,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Custom",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isCustom
                                        ? brandOrange
                                        : primaryAccent,
                                    fontWeight: isCustom
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  /// CUSTOM NUMBER PICKER CONTAINER
                  if (isCustom) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Text(
                            "Repeat every",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: NumberPicker(
                              value: selectedMonths,
                              minValue: 1,
                              maxValue: 24,
                              axis: Axis.horizontal,
                              itemWidth: 40,
                              itemHeight: 38,
                              haptics: true,
                              selectedTextStyle: const TextStyle(
                                color: brandOrange,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                              textStyle: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                              onChanged: (value) {
                                setState(() {
                                  selectedMonths = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            selectedMonths == 1 ? "Month" : "Months",
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: primaryAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  /// NEXT DATE PREVIEW CARD
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_available_rounded,
                          size: 18,
                          color: primaryAccent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade700,
                              ),
                              children: [
                                const TextSpan(
                                  text: "Next scheduled alert: ",
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                TextSpan(
                                  text: DateFormat("dd MMM yyyy")
                                      .format(nextReminder),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: primaryAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),

          /// BOTTOM BUTTON CONTAINER
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery
                  .of(context)
                  .padding
                  .bottom + 16,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                )
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandOrange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.isEdit
                          ? Icons.check_circle_rounded
                          : Icons.notifications_active_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.isEdit ? "Save Preferences" : "Enable Reminder",
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _intervalChip(int months) {
    final isSelected = selectedMonths == months && !isCustom;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedMonths = months;
            isCustom = false;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 64,
          decoration: BoxDecoration(
            color: isSelected
                ? brandOrange.withOpacity(0.08)
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? brandOrange : Colors.grey.shade300,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "$months",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? brandOrange : primaryAccent,
                ),
              ),
              Text(
                months == 1 ? "Month" : "Months",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? brandOrange : Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}