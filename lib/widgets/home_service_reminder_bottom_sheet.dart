import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../screens/service_detail_page.dart';

class ServiceReminderBottomSheet extends StatefulWidget {
  final QueryDocumentSnapshot reminderDoc;
  final Map<String, dynamic> reminderData;

  const ServiceReminderBottomSheet({
    super.key,
    required this.reminderDoc,
    required this.reminderData,
  });

  @override
  State<ServiceReminderBottomSheet> createState() =>
      _ServiceReminderBottomSheetState();
}

class _ServiceReminderBottomSheetState
    extends State<ServiceReminderBottomSheet> {
  bool _isSnoozing = false;

  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _primaryOrangeBorder = Color(0xFFFFC7AD);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF4B5563);
  static const Color _hairline = Color(0xFFE5E7EB);
  static const Color _surfaceSubtle = Color(0xFFF9FAFB);

  Future<void> _remindLater() async {
    if (_isSnoozing) return;
    setState(() => _isSnoozing = true);

    try {
      await widget.reminderDoc.reference.update({
        "nextReminderDate": Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 7)),
        ),
        "updatedAt": FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSnoozing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't update reminder. Please try again."),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _bookAgain() {
    final serviceId = widget.reminderData["serviceId"];
    Navigator.pop(context);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceDetailPage(serviceId: serviceId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final serviceName =
    (widget.reminderData["serviceName"] as String?)
        ?.trim()
        .isNotEmpty == true
        ? widget.reminderData["serviceName"] as String
        : "Home Service";

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            /// DRAG HANDLE
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: _hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),

            const SizedBox(height: 18),

            /// HEADER ROW
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  child: Image.asset(
                    "assets/images/icons/service_reminder_icon.png",
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "SERVICE REMINDER",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: _inkSecondary,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        "Time for your next service",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          height: 1.2,
                          color: _inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            /// SERVICE CONTEXT CARD
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: _primaryOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          serviceName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Your previous service was completed a while ago. Book again to keep everything clean and professionally maintained.",
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: _inkSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            /// ACTION BUTTONS
            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _isSnoozing ? null : _remindLater,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _inkPrimary,
                        side: const BorderSide(color: _hairline, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: _isSnoozing
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _inkPrimary,
                        ),
                      )
                          : const Text(
                        "Later",
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 6,
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _bookAgain,
                      style: FilledButton.styleFrom(
                        backgroundColor: _primaryOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Book Again",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}