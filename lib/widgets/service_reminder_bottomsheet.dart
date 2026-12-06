import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  State<ServiceReminderBottomSheet> createState() =>
      _ServiceReminderBottomSheetState();
}

class _ServiceReminderBottomSheetState
    extends State<ServiceReminderBottomSheet> {
  late int selectedMonths;
  late bool isEnabled;
  bool isCustom = false;

  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _primaryOrangeBorder = Color(0xFFFFC7AD);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF4B5563);
  static const Color _hairline = Color(0xFFE5E7EB);
  static const Color _surfaceSubtle = Color(0xFFF9FAFB);

  static const List<int> _quickCustomMonths = [1, 2, 4, 8, 18];

  @override
  void initState() {
    super.initState();
    selectedMonths = widget.initialMonths.clamp(1, 24);
    isEnabled = widget.initialEnabled;

    if (selectedMonths != 3 && selectedMonths != 6 && selectedMonths != 12) {
      isCustom = true;
    }
  }

  void _updateCustomMonths(int newMonths) {
    final clamped = newMonths.clamp(1, 24);
    if (clamped == selectedMonths) return;
    HapticFeedback.selectionClick();
    setState(() {
      selectedMonths = clamped;
    });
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
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 16),

          /// HEADER BAR
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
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
                          letterSpacing: -0.4,
                          color: _inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isEdit
                            ? "Adjust frequency or pause notifications"
                            : widget.serviceName.isNotEmpty
                            ? "Get notified for ${widget.serviceName}"
                            : "Get notified when next service is due",
                        style: const TextStyle(
                          fontSize: 13,
                          color: _inkSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: _inkPrimary,
                    size: 20,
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

          /// CONTENT BODY
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),

                  /// STATUS CARD (SWITCH / INFO)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _hairline),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isEnabled
                                ? _primaryOrangeSoft
                                : _surfaceSubtle,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isEnabled
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_off_rounded,
                            color: isEnabled ? _primaryOrange : _inkSecondary,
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
                                  color: _inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.isEdit
                                    ? (isEnabled
                                    ? "We'll remind you automatically when service is due."
                                    : "You won't receive upcoming alerts for this service.")
                                    : "We will send a quick nudge so you never forget to schedule.",
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: _inkSecondary,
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
                            activeColor: _primaryOrange,
                            activeTrackColor:
                            _primaryOrange.withValues(alpha: 0.35),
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

                  const SizedBox(height: 20),

                  /// SECTION TITLE
                  const Row(
                    children: [
                      Icon(
                        Icons.repeat_rounded,
                        size: 18,
                        color: _inkPrimary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        "Reminder Frequency",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _inkPrimary,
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
                                  ? _primaryOrangeSoft
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCustom ? _primaryOrange : _hairline,
                                width: isCustom ? 1.6 : 1.0,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 18,
                                  color: isCustom
                                      ? _primaryOrange
                                      : _inkPrimary,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  "Custom",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isCustom
                                        ? _primaryOrange
                                        : _inkPrimary,
                                    fontWeight: isCustom
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  /// REDESIGNED MODERN CUSTOM INTERVAL STEPPER + QUICK PILLS
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child: isCustom
                        ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        "CUSTOM CYCLE",
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                          color: _inkSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        selectedMonths == 1
                                            ? "Every 1 Month"
                                            : "Every $selectedMonths Months",
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: _inkPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                /// TACTILE STEPPER CONTROL
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: _surfaceSubtle,
                                    borderRadius:
                                    BorderRadius.circular(12),
                                    border: Border.all(color: _hairline),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _stepperButton(
                                        icon: Icons.remove_rounded,
                                        enabled: selectedMonths > 1,
                                        onTap: () =>
                                            _updateCustomMonths(
                                              selectedMonths - 1,
                                            ),
                                      ),
                                      SizedBox(
                                        width: 44,
                                        child: Text(
                                          "${selectedMonths}m",
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: _primaryOrange,
                                          ),
                                        ),
                                      ),
                                      _stepperButton(
                                        icon: Icons.add_rounded,
                                        enabled: selectedMonths < 24,
                                        onTap: () =>
                                            _updateCustomMonths(
                                              selectedMonths + 1,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            /// QUICK CUSTOM PRESET PILLS
                            Row(
                              children: _quickCustomMonths.map((m) {
                                final active = selectedMonths == m;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: m == _quickCustomMonths.last
                                          ? 0
                                          : 6,
                                    ),
                                    child: GestureDetector(
                                      onTap: () => _updateCustomMonths(m),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 140,
                                        ),
                                        padding:
                                        const EdgeInsets.symmetric(
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? _primaryOrange
                                              : _surfaceSubtle,
                                          borderRadius:
                                          BorderRadius.circular(9),
                                          border: Border.all(
                                            color: active
                                                ? _primaryOrange
                                                : _hairline,
                                          ),
                                        ),
                                        child: Text(
                                          "$m mo",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: active
                                                ? Colors.white
                                                : _inkPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    )
                        : const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 16),

                  /// HIGHLIGHTED NEXT SCHEDULED DATE CARD
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isEnabled ? _primaryOrangeSoft : _surfaceSubtle,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isEnabled ? _primaryOrangeBorder : _hairline,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            color: isEnabled ? _primaryOrange : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: isEnabled
                                ? null
                                : Border.all(color: _hairline),
                          ),
                          child: Icon(
                            Icons.event_available_rounded,
                            size: 20,
                            color: isEnabled ? Colors.white : _inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "NEXT SCHEDULED DATE",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: isEnabled
                                      ? _primaryOrange
                                      : _inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isEnabled
                                    ? DateFormat("EEE, dd MMM yyyy")
                                    .format(nextReminder)
                                    : "Schedule Paused",
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: _inkPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color:
                              isEnabled ? _primaryOrangeBorder : _hairline,
                            ),
                          ),
                          child: Text(
                            isEnabled
                                ? (selectedMonths == 1
                                ? "In ~1 mo"
                                : "In ~$selectedMonths mos")
                                : "OFF",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color:
                              isEnabled ? _primaryOrange : _inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),
                ],
              ),
            ),
          ),

          /// BOTTOM BUTTON CONTAINER
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery
                  .of(context)
                  .padding
                  .bottom + 16,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: _hairline)),
            ),
            child: SizedBox(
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
                        fontSize: 15.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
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

  Widget _stepperButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 32,
        width: 32,
        decoration: BoxDecoration(
          color: enabled ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: enabled ? Border.all(color: _hairline) : null,
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? _inkPrimary : const Color(0xFFD1D5DB),
        ),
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
            color: isSelected ? _primaryOrangeSoft : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? _primaryOrange : _hairline,
              width: isSelected ? 1.6 : 1.0,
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
                  color: isSelected ? _primaryOrange : _inkPrimary,
                ),
              ),
              Text(
                months == 1 ? "Month" : "Months",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? _primaryOrange : _inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}