import 'package:flutter/material.dart';
import 'package:the_wash/models/support_ticket_model.dart';

class TicketStatusChip extends StatelessWidget {
  final SupportTicketStatus status;
  final bool compact;
  final bool showIcon;

  const TicketStatusChip({
    super.key,
    required this.status,
    this.compact = false,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final config = _statusConfig(status);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: config.color.withOpacity(.12),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(
          color: config.color.withOpacity(.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(
              config.icon,
              size: compact ? 14 : 16,
              color: config.color,
            ),
            const SizedBox(width: 6),
          ],

          Text(
            config.title,
            style: TextStyle(
              color: config.color,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class TicketStatusConfig {
  final String title;
  final Color color;
  final IconData icon;

  const TicketStatusConfig({
    required this.title,
    required this.color,
    required this.icon,
  });
}

TicketStatusConfig _statusConfig(SupportTicketStatus status,) {
  switch (status) {
    case SupportTicketStatus.open:
      return const TicketStatusConfig(
        title: "Open",
        color: Colors.blue,
        icon: Icons.fiber_new_rounded,
      );

    case SupportTicketStatus.assigned:
      return const TicketStatusConfig(
        title: "Assigned",
        color: Colors.orange,
        icon: Icons.assignment_ind_rounded,
      );

    case SupportTicketStatus.inProgress:
      return const TicketStatusConfig(
        title: "In Progress",
        color: Colors.deepOrange,
        icon: Icons.autorenew_rounded,
      );

    case SupportTicketStatus.waitingForCustomer:
      return const TicketStatusConfig(
        title: "Waiting",
        color: Colors.purple,
        icon: Icons.hourglass_top_rounded,
      );

    case SupportTicketStatus.resolved:
      return const TicketStatusConfig(
        title: "Resolved",
        color: Colors.green,
        icon: Icons.verified_rounded,
      );

    case SupportTicketStatus.closed:
      return const TicketStatusConfig(
        title: "Closed",
        color: Colors.grey,
        icon: Icons.check_circle_rounded,
      );
  }
}
