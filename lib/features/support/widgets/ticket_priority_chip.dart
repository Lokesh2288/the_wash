import 'package:flutter/material.dart';
import 'package:the_wash/models/support_ticket_model.dart';

class TicketPriorityChip extends StatelessWidget {
  final SupportTicketPriority priority;
  final bool compact;
  final bool showIcon;

  const TicketPriorityChip({
    super.key,
    required this.priority,
    this.compact = false,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final config = _priorityConfig(priority);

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

class TicketPriorityConfig {
  final String title;
  final Color color;
  final IconData icon;

  const TicketPriorityConfig({
    required this.title,
    required this.color,
    required this.icon,
  });
}

TicketPriorityConfig _priorityConfig(SupportTicketPriority priority,) {
  switch (priority) {
    case SupportTicketPriority.low:
      return const TicketPriorityConfig(
        title: 'Low',
        color: Colors.green,
        icon: Icons.keyboard_arrow_down_rounded,
      );

    case SupportTicketPriority.medium:
      return const TicketPriorityConfig(
        title: 'Medium',
        color: Colors.orange,
        icon: Icons.remove_rounded,
      );

    case SupportTicketPriority.high:
      return const TicketPriorityConfig(
        title: 'High',
        color: Colors.deepOrange,
        icon: Icons.keyboard_arrow_up_rounded,
      );

    case SupportTicketPriority.critical:
      return const TicketPriorityConfig(
        title: 'Critical',
        color: Colors.red,
        icon: Icons.priority_high_rounded,
      );
  }
}
