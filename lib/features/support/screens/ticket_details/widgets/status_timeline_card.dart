import 'package:flutter/material.dart';
import 'package:the_wash/models/support_ticket_model.dart';

class StatusTimelineCard extends StatelessWidget {
  final SupportTicketModel ticket;

  const StatusTimelineCard({
    super.key,
    required this.ticket,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isClosed = ticket.isClosed;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: Colors.grey.shade200,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Ticket Progress",
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                    fontSize: 18,
                  ),
                ),
                _buildStatusPill(ticket.status.name),
              ],
            ),

            const SizedBox(height: 20),

            // Horizontal Visual Progress Tracker
            Row(
              children: [
                _buildProgressStep(
                  step: 1,
                  label: "Submitted",
                  isCompleted: true,
                  isActive: false,
                ),
                _buildStepConnector(isCompleted: true),
                _buildProgressStep(
                  step: 2,
                  label: "Review",
                  isCompleted: isClosed,
                  isActive: !isClosed,
                ),
                _buildStepConnector(isCompleted: isClosed),
                _buildProgressStep(
                  step: 3,
                  label: "Resolved",
                  isCompleted: isClosed,
                  isActive: false,
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Informational Banner with User Guidance Text
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                // Very light sky blue tint vs cool slate gray
                color: isClosed ? const Color(0xFFF8FAFC) : const Color(
                    0xFFF0F9FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  // Sky blue border vs subtle cool border
                  color: isClosed ? const Color(0xFFE2E8F0) : const Color(
                      0xFFBAE6FD),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isClosed ? Icons.check_circle_outline_rounded : Icons
                        .info_outline_rounded,
                    size: 20,
                    // Vibrant sky blue icon for active state
                    color: isClosed ? const Color(0xFF64748B) : const Color(
                        0xFF0284C7),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isClosed
                              ? "Ticket Closed"
                              : "Working on your request",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            // Deep sky blue heading for strong readability
                            color: isClosed
                                ? const Color(0xFF475569)
                                : const Color(0xFF0369A1),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isClosed
                              ? "This support ticket has been resolved. If you still experience issues, feel free to reopen it."
                              : "Our support agents typically respond within 2–4 hours. You will receive updates here directly.",
                          style: TextStyle(
                            fontSize: 12,
                            // Muted cyan/blue for body copy
                            color: isClosed
                                ? const Color(0xFF64748B)
                                : const Color(0xFF0C4A6E),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressStep({
    required int step,
    required String label,
    required bool isCompleted,
    required bool isActive,
  }) {
    Color circleColor = Colors.grey.shade200;
    Color textColor = Colors.grey.shade500;
    Widget child = Text(
      "$step",
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: Colors.grey.shade600,
      ),
    );

    if (isCompleted) {
      circleColor = const Color(0xFF2E7D32);
      textColor = Colors.black87;
      child = const Icon(Icons.check, size: 14, color: Colors.white);
    } else if (isActive) {
      circleColor = const Color(0xFFFF5E00);
      textColor = const Color(0xFFFF5E00);
      child = const Text(
        "•",
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: circleColor,
            shape: BoxShape.circle,
            boxShadow: isActive
                ? [
              BoxShadow(
                color: const Color(0xFFFF5E00).withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]
                : [],
          ),
          child: Center(child: child),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isActive || isCompleted ? FontWeight.w700 : FontWeight
                .w500,
            color: textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildStepConnector({required bool isCompleted}) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 20, left: 4, right: 4),
        color: isCompleted ? const Color(0xFF2E7D32) : Colors.grey.shade200,
      ),
    );
  }

  Widget _buildStatusPill(String status) {
    final formattedStatus = status.replaceAllMapped(
      RegExp(r'[A-Z]'),
          (m) => ' ${m.group(0)}',
    ).trim();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        formattedStatus.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Color(0xFF2E7D32),
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}