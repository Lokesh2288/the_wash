import 'package:flutter/material.dart';
import 'package:the_wash/models/support_ticket_model.dart';

import '../theme/support_theme.dart';

class PrioritySelector extends StatelessWidget {
  final SupportTicketPriority selectedPriority;
  final ValueChanged<SupportTicketPriority> onChanged;
  final bool showTitle;

  const PrioritySelector({
    super.key,
    required this.selectedPriority,
    required this.onChanged,
    this.showTitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final priorities = [
      _PriorityItem(
        priority: SupportTicketPriority.low,
        title: 'Low',
        subtitle: 'General questions or non-urgent requests',
        color: SupportColors.low,
        icon: Icons.keyboard_arrow_down_rounded,
      ),
      _PriorityItem(
        priority: SupportTicketPriority.medium,
        title: 'Medium',
        subtitle: 'Standard assistance needed',
        color: SupportColors.medium,
        icon: Icons.remove_rounded,
      ),
      _PriorityItem(
        priority: SupportTicketPriority.high,
        title: 'High',
        subtitle: 'Service or booking issue impacting plans',
        color: SupportColors.high,
        icon: Icons.keyboard_arrow_up_rounded,
      ),
      _PriorityItem(
        priority: SupportTicketPriority.critical,
        title: 'Critical',
        subtitle: 'Urgent issue requiring immediate attention',
        color: SupportColors.critical,
        icon: Icons.priority_high_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          const Text(
            'Priority',
            style: SupportTextStyles.subtitle,
          ),
          const SizedBox(height: SupportSpacing.sm + 4),
        ],
        ...priorities.map(
              (item) =>
              Padding(
                padding: const EdgeInsets.only(bottom: SupportSpacing.sm + 2),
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: SupportRadius.md,
        onTap: onTap,
        child: AnimatedContainer(
          duration: SupportAnimation.fast,
          padding: const EdgeInsets.symmetric(
            horizontal: SupportSpacing.sm + 6,
            vertical: SupportSpacing.sm + 4,
          ),
          decoration: BoxDecoration(
            color: selected
                ? item.color.withOpacity(0.08)
                : SupportColors.card,
            borderRadius: SupportRadius.md,
            border: Border.all(
              color: selected ? item.color : SupportColors.divider,
              width: selected ? 1.75 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(selected ? 0.16 : 0.10),
                  borderRadius: SupportRadius.sm,
                ),
                child: Icon(
                  item.icon,
                  color: item.color,
                  size: 20,
                ),
              ),
              const SizedBox(width: SupportSpacing.sm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: SupportTextStyles.subtitle.copyWith(
                        fontSize: 14.5,
                        color: SupportColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      style: SupportTextStyles.caption.copyWith(
                        color: SupportColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SupportSpacing.sm),
              AnimatedSwitcher(
                duration: SupportAnimation.fast,
                child: selected
                    ? Icon(
                  Icons.check_circle_rounded,
                  key: ValueKey(item.title),
                  color: item.color,
                  size: 20,
                )
                    : Container(
                  key: const ValueKey('unselected'),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: SupportColors.divider,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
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