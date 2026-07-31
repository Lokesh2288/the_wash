import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import '../../theme/support_theme.dart';
import '../../utils/support_extensions.dart';
import '../../widgets/ticket_priority_chip.dart';
import '../../widgets/ticket_status_chip.dart';

class TicketHeader extends StatelessWidget {
  const TicketHeader({
    super.key,
    required this.ticket,
  });

  final SupportTicketModel ticket;

  @override
  Widget build(BuildContext context) {
    final createdDate = ticket.createdAt != null
        ? DateFormat(
      "dd MMM yyyy • hh:mm a",
    ).format(ticket.createdAt!.toDate())
        : "--";

    final updatedDate = ticket.updatedAt != null
        ? DateFormat(
      "dd MMM yyyy • hh:mm a",
    ).format(ticket.updatedAt!.toDate())
        : createdDate;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: SupportRadius.lg,
        boxShadow: SupportShadows.card,
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [

          //-------------------------------------------------------
          // Ticket Number + Category Icon
          //-------------------------------------------------------

          Row(
            children: [

              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: ticket.status.color
                      .withOpacity(.10),
                  borderRadius:
                  BorderRadius.circular(16),
                ),
                child: Icon(
                  _categoryIcon(),
                  color: ticket.status.color,
                  size: 28,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [

                    Text(
                      ticket.ticketNumber,
                      style:
                      SupportTextStyles.heading,
                    ),

                    const SizedBox(height: 4),

                    Text(
                      ticket.category,
                      style:
                      SupportTextStyles.body,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          //-------------------------------------------------------
          // Status & Priority
          //-------------------------------------------------------

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [

              TicketStatusChip(
                status: ticket.status,
              ),

              TicketPriorityChip(
                priority: ticket.priority,
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Divider(),

          const SizedBox(height: 12),

          //-------------------------------------------------------
          // Dates
          //-------------------------------------------------------

          Row(
            children: [

              Expanded(
                child: _InfoTile(
                  icon: Icons.calendar_today_rounded,
                  title: "Created",
                  value: createdDate,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: _InfoTile(
                  icon: Icons.update_rounded,
                  title: "Last Updated",
                  value: updatedDate,
                ),
              ),
            ],
          ),

          if (ticket.assignedAgentName != null &&
              ticket.assignedAgentName!.isNotEmpty) ...[
            const SizedBox(height: 20),

            const Divider(),

            const SizedBox(height: 12),

            Row(
              children: [

                const CircleAvatar(
                  radius: 20,
                  backgroundColor:
                  SupportColors.primary,
                  child: Icon(
                    Icons.support_agent_rounded,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [

                      const Text(
                        "Assigned Support",
                        style:
                        SupportTextStyles.caption,
                      ),

                      const SizedBox(height: 2),

                      Text(
                        ticket.assignedAgentName!,
                        style:
                        SupportTextStyles.subtitle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  IconData _categoryIcon() {
    switch (ticket.category.toLowerCase()) {
      case "booking":
        return Icons.calendar_month_rounded;

      case "payment":
        return Icons.payment_rounded;

      case "refund":
        return Icons.currency_exchange_rounded;

      case "invoice":
        return Icons.receipt_long_rounded;

      case "technician":
        return Icons.engineering_rounded;

      case "service":
        return Icons.cleaning_services_rounded;

      case "account":
        return Icons.person_outline_rounded;

      case "offer":
        return Icons.local_offer_rounded;

      case "reminder":
        return Icons.notifications_active_rounded;

      case "app":
        return Icons.phone_android_rounded;

      default:
        return Icons.help_outline_rounded;
    }
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [

        Icon(
          icon,
          size: 20,
          color: SupportColors.primary,
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [

              Text(
                title,
                style:
                SupportTextStyles.caption,
              ),

              const SizedBox(height: 4),

              Text(
                value,
                style:
                SupportTextStyles.body,
              ),
            ],
          ),
        ),
      ],
    );
  }
}