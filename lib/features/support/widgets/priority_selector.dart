import 'package:flutter/material.dart';
import 'package:the_wash/models/support_ticket_model.dart';

class PrioritySelector extends StatelessWidget {
  final SupportTicketPriority selectedPriority;
  final ValueChanged<SupportTicketPriority> onChanged;

  const PrioritySelector({
    super.key,
    required this.selectedPriority,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final priorities = [
      _PriorityItem(
        priority: SupportTicketPriority.low,
        title: "Low",
        subtitle: "General questions",
        color: Colors.green,
        icon: Icons.keyboard_arrow_down_rounded,
      ),
      _PriorityItem(
        priority: SupportTicketPriority.medium,
        title: "Medium",
        subtitle: "Need assistance",
        color: Colors.orange,
        icon: Icons.remove_rounded,
      ),
      _PriorityItem(
        priority: SupportTicketPriority.high,
        title: "High",
        subtitle: "Service issue",
        color: Colors.deepOrange,
        icon: Icons.keyboard_arrow_up_rounded,
      ),
      _PriorityItem(
        priority: SupportTicketPriority.critical,
        title: "Critical",
        subtitle: "Immediate attention",
        color: Colors.red,
        icon: Icons.priority_high_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Priority",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 12),

        ...priorities.map(
              (item) =>
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PriorityCard(
                  item: item,
                  selected: item.priority == selectedPriority,
                  onTap: () => onChanged(item.priority),
                ),
              ),
        ),
      ],
    );
  }
}

class _PriorityCard extends StatelessWidget {
  final _PriorityItem item;
  final bool selected;
  final VoidCallback onTap;

  const _PriorityCard({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? item.color.withOpacity(.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? item.color
                : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
            BoxShadow(
              color: item.color.withOpacity(.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ]
              : null,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: item.color.withOpacity(.12),
              child: Icon(
                item.icon,
                color: item.color,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    item.subtitle,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            AnimatedSwitcher(
              duration:
              const Duration(milliseconds: 250),
              child: selected
                  ? Icon(
                Icons.check_circle,
                key: ValueKey(item.title),
                color: item.color,
              )
                  : const SizedBox(
                key: ValueKey("empty"),
                width: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityItem {
  final SupportTicketPriority priority;
  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;

  const _PriorityItem({
    required this.priority,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
  });
}
