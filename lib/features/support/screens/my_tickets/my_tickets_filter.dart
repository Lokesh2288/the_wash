import 'package:flutter/material.dart';

import '../../theme/support_theme.dart';
import 'my_tickets_controller.dart';

class MyTicketsFilter extends StatelessWidget {
  const MyTicketsFilter({
    super.key,
    required this.controller,
    this.ticketCounts,
  });

  final MyTicketsController controller;

  /// Optional ticket count for each filter.
  final Map<TicketFilter, int>? ticketCounts;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: SupportSpacing.md,
            ),
            itemCount: TicketFilter.values.length,
            separatorBuilder: (_, __) =>
            const SizedBox(
              width: SupportSpacing.sm,
            ),
            itemBuilder: (_, index) {
              final filter = TicketFilter.values[index];
              return _FilterChip(
                filter: filter,
                selected: controller.selectedFilter == filter,
                count: ticketCounts?[filter],
                onTap: () => controller.changeFilter(filter),
              );
            },
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.filter,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final TicketFilter filter;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final color = _color(filter);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: SupportRadius.xl,
        onTap: onTap,
        child: AnimatedContainer(
          duration: SupportAnimation.fast,
          padding: const EdgeInsets.symmetric(
            horizontal: SupportSpacing.sm + 4,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: selected ? color : SupportColors.card,
            borderRadius: SupportRadius.xl,
            border: Border.all(
              color: selected ? color : SupportColors.divider,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _icon(filter),
                size: 16,
                color: selected ? Colors.white : color,
              ),
              const SizedBox(width: 6),
              Text(
                _title(filter),
                style: SupportTextStyles.caption.copyWith(
                  fontSize: 12.5,
                  color: selected ? Colors.white : SupportColors.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withOpacity(0.22)
                        : color.withOpacity(0.12),
                    borderRadius: SupportRadius.xl,
                  ),
                  child: Text(
                    count.toString(),
                    style: SupportTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : color,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _title(TicketFilter filter) {
    switch (filter) {
      case TicketFilter.all:
        return 'All';
      case TicketFilter.open:
        return 'Open';
      case TicketFilter.assigned:
        return 'Assigned';
      case TicketFilter.inProgress:
        return 'In Progress';
      case TicketFilter.waiting:
        return 'Waiting';
      case TicketFilter.resolved:
        return 'Resolved';
      case TicketFilter.closed:
        return 'Closed';
    }
  }

  IconData _icon(TicketFilter filter) {
    switch (filter) {
      case TicketFilter.all:
        return Icons.list_alt_rounded;
      case TicketFilter.open:
        return Icons.fiber_new_rounded;
      case TicketFilter.assigned:
        return Icons.assignment_ind_rounded;
      case TicketFilter.inProgress:
        return Icons.autorenew_rounded;
      case TicketFilter.waiting:
        return Icons.hourglass_top_rounded;
      case TicketFilter.resolved:
        return Icons.verified_rounded;
      case TicketFilter.closed:
        return Icons.check_circle_rounded;
    }
  }

  Color _color(TicketFilter filter) {
    switch (filter) {
      case TicketFilter.all:
        return SupportColors.primary;
      case TicketFilter.open:
        return SupportColors.open;
      case TicketFilter.assigned:
        return SupportColors.assigned;
      case TicketFilter.inProgress:
        return SupportColors.inProgress;
      case TicketFilter.waiting:
        return SupportColors.waiting;
      case TicketFilter.resolved:
        return SupportColors.resolved;
      case TicketFilter.closed:
        return SupportColors.closed;
    }
  }
}