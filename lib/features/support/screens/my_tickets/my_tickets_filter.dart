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
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
            ),
            children: TicketFilter.values.map((filter) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _FilterChip(
                  filter: filter,
                  selected:
                  controller.selectedFilter == filter,
                  count: ticketCounts?[filter],
                  onTap: () =>
                      controller.changeFilter(filter),
                ),
              );
            }).toList(),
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

    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected
              ? color
              : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected
                ? color
                : SupportColors.divider,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _icon(filter),
              size: 18,
              color: selected
                  ? Colors.white
                  : color,
            ),

            const SizedBox(width: 6),

            Text(
              _title(filter),
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : color,
                fontWeight: FontWeight.w600,
              ),
            ),

            if (count != null) ...[
              const SizedBox(width: 6),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white24
                      : color.withOpacity(.15),
                  borderRadius:
                  BorderRadius.circular(20),
                ),
                child: Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? Colors.white
                        : color,
                  ),
                ),
              ),
            ],
          ],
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