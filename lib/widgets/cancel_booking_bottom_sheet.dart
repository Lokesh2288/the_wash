import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CancelBookingBottomSheet {
  static const Color _ink = Color(0xFF101010);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE9EDF2);
  static const Color _surface = Colors.white;
  static const Color _cancelButton = Color(0xFFE53935);
  static const Color _keepButton = Color(0xFFFF8A00);

  static const List<Map<String, dynamic>> _reasons = [
    {
      'label': 'I booked by accident',
      'icon': Icons.error_outline_rounded,
    },
    {
      'label': 'Changed my plans',
      'icon': Icons.event_busy_rounded,
    },
    {
      'label': 'Booked wrong service',
      'icon': Icons.miscellaneous_services_rounded,
    },
    {
      'label': 'Not available at home',
      'icon': Icons.home_outlined,
    },
    {
      'label': 'Agent delay',
      'icon': Icons.access_time_rounded,
    },
  ];

  static Future<void> show({
    required BuildContext context,
    required String bookingId,
    required DateTime serviceDate,
    required Timestamp? bookingDate,
    required String status,
    required Future<void> Function(
        BuildContext context,
        String bookingId,
        DateTime serviceDate,
        Timestamp? bookingDate,
        String status,
        String reason,
        ) onCancel,
  }) async {
    final parentContext = context;
    String selectedReason = 'I booked by accident';
    bool isSubmitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final bottomInset = MediaQuery
                .of(context)
                .viewInsets
                .bottom;
            return Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery
                      .of(context)
                      .size
                      .height * 0.88,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 46,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cancel Booking',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: _ink,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'We’re sorry to see you go.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: _muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(sheetContext),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.black87,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFF3F4F6),
                              padding: const EdgeInsets.all(8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(
                      height: 20,
                      thickness: 1,
                      color: Color(0xFFF1F1F5),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Why are you cancelling?',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Select a reason to help us improve our service.',
                              style: TextStyle(
                                fontSize: 12,
                                color: _muted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ..._reasons.map((item) {
                              final label = item['label'] as String;
                              final icon = item['icon'] as IconData;
                              final isSelected = selectedReason == label;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 9),
                                child: InkWell(
                                  onTap: isSubmitting
                                      ? null
                                      : () =>
                                      setState(() {
                                        selectedReason = label;
                                      }),
                                  borderRadius: BorderRadius.circular(14),
                                  child: AnimatedContainer(
                                    duration:
                                    const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 13,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFFFFF7F1)
                                          : _surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFFFF8A00)
                                            : _border,
                                        width: isSelected ? 1.4 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          icon,
                                          size: 19,
                                          color: isSelected
                                              ? const Color(0xFFE66A00)
                                              : _muted,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            label,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: _ink,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          isSelected
                                              ? Icons.radio_button_checked
                                              : Icons.radio_button_off,
                                          size: 19,
                                          color: isSelected
                                              ? const Color(0xFFFF8A00)
                                              : const Color(0xFFCBD5E1),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFBFDBFE),
                                ),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 18,
                                    color: const Color(0xFF2563EB),
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Need a different date or time? You can reschedule your booking instead of cancelling it.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.45,
                                        color: Color(0xFF1D4ED8),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFF1F1F5)),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: isSubmitting
                                    ? null
                                    : () async {
                                  setState(() => isSubmitting = true);
                                  final reason = selectedReason;
                                  Navigator.pop(sheetContext);
                                  await onCancel(
                                    parentContext,
                                    bookingId,
                                    serviceDate,
                                    bookingDate,
                                    status,
                                    reason,
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _cancelButton,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                  const Color(0xFF9CA3AF),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                child: isSubmitting
                                    ? const SizedBox(
                                  height: 19,
                                  width: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                    : const Text(
                                  'Confirm Cancellation',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 9),
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: OutlinedButton(
                                onPressed: isSubmitting
                                    ? null
                                    : () => Navigator.pop(sheetContext),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _keepButton,
                                  side: const BorderSide(
                                    color: _keepButton,
                                    width: 1.3,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                child: const Text(
                                  'Keep My Booking',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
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
          },
        );
      },
    );
  }
}