import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import '../theme/support_theme.dart';
import 'ticket_status_chip.dart';
import 'ticket_priority_chip.dart';

class TicketCard extends StatelessWidget {
  final SupportTicketModel ticket;
  final VoidCallback? onTap;
  final bool showBooking;
  final bool showPriority;

  const TicketCard({
    super.key,
    required this.ticket,
    this.onTap,
    this.showBooking = true,
    this.showPriority = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SupportColors.card,
        borderRadius: SupportRadius.md,
        border: Border.all(
          color: SupportColors.divider,
          width: 1,
        ),
        boxShadow: SupportShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: SupportRadius.md,
          onTap: onTap,
          child: Padding(
            padding: SupportSpacing.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// Top Row: Ticket ID, Category & Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: SupportColors.primary.withOpacity(0.10),
                        borderRadius: SupportRadius.xs,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.confirmation_number_outlined,
                            size: 14,
                            color: SupportColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '#${ticket.ticketNumber}',
                            style: SupportTextStyles.caption.copyWith(
                              color: SupportColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: SupportSpacing.sm),
                    Expanded(
                      child: Text(
                        ticket.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportTextStyles.caption.copyWith(
                          fontSize: 12.5,
                          color: SupportColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: SupportSpacing.sm),
                    TicketStatusChip(
                      status: ticket.status,
                      compact: true,
                    ),
                  ],
                ),

                const SizedBox(height: SupportSpacing.sm + 4),

                /// Subject
                Text(
                  ticket.subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SupportTextStyles.subtitle.copyWith(
                    fontSize: 15.5,
                    height: 1.25,
                  ),
                ),

                const SizedBox(height: 6),

                /// Description Snippet
                Text(
                  ticket.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: SupportTextStyles.body.copyWith(
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: SupportSpacing.sm + 6),

                const Divider(
                  height: 1,
                  thickness: 1,
                  color: SupportColors.divider,
                ),

                const SizedBox(height: SupportSpacing.sm + 2),

                /// Footer Metadata
                Row(
                  children: [
                    if (showBooking && ticket.bookingNumber != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: SupportColors.background,
                          borderRadius: SupportRadius.xs,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.receipt_long_rounded,
                              size: 13,
                              color: SupportColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              ticket.bookingNumber!,
                              style: SupportTextStyles.caption.copyWith(
                                color: SupportColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: SupportSpacing.sm),
                    ],

                    if (showPriority)
                      TicketPriorityChip(
                        priority: ticket.priority,
                        compact: true,
                      ),

                    const Spacer(),

                    if (ticket.createdAt != null)
                      Text(
                        DateFormat('dd MMM yyyy').format(
                          ticket.createdAt!.toDate(),
                        ),
                        style: SupportTextStyles.caption.copyWith(
                          color: SupportColors.textHint,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                    const SizedBox(width: 2),

                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: SupportColors.textHint,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}