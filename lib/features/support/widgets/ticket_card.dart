import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:the_wash/models/support_ticket_model.dart';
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

  static const Color _primary = Color(0xFFFF8A00);

  @override
  Widget build(BuildContext context) {
    return Container(
      // margin: const EdgeInsets.symmetric(
      //   horizontal: 16,
      //   vertical: 6,
      // ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // border: Border.all(
        //   color: const Color(0xEFEFEF80),
        //   width: 1.2,
        // ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// Top Bar: Ticket ID, Category & Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Category & ID Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.confirmation_number_outlined,
                            size: 14,
                            color: _primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "#${ticket.ticketNumber}",
                            style: const TextStyle(
                              color: _primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ticket.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TicketStatusChip(
                      status: ticket.status,
                      compact: true,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                /// Subject Title
                Text(
                  ticket.subject,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937), // Dark slate text
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 6),

                /// Description Snippet
                Text(
                  ticket.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 14),

                /// Divider line for subtle structural separation
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Colors.grey.shade100,
                ),

                const SizedBox(height: 12),

                /// Bottom Metadata Footer
                Row(
                  children: [
                    if (showBooking && ticket.bookingNumber != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_rounded,
                              size: 14,
                              color: Colors.grey.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              ticket.bookingNumber!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],

                    if (showPriority)
                      TicketPriorityChip(
                        priority: ticket.priority,
                        compact: true,
                      ),

                    const Spacer(),

                    if (ticket.createdAt != null)
                      Text(
                        DateFormat("dd MMM yyyy").format(
                          ticket.createdAt!.toDate(),
                        ),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                    const SizedBox(width: 4),

                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: Colors.grey.shade400,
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