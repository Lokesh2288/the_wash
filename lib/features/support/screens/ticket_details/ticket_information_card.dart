import 'package:flutter/material.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import '../../theme/support_theme.dart';

class TicketInformationCard extends StatelessWidget {
  const TicketInformationCard({
    super.key,
    required this.ticket,
  });

  final SupportTicketModel ticket;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
      ),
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

          //--------------------------------------------------------------------
          // Title
          //--------------------------------------------------------------------

          Row(
            children: [

              const Icon(
                Icons.description_outlined,
                color: SupportColors.primary,
              ),

              const SizedBox(width: 10),

              Text(
                "Issue Details",
                style: SupportTextStyles.heading,
              ),
            ],
          ),

          const SizedBox(height: 20),

          //--------------------------------------------------------------------
          // Category
          //--------------------------------------------------------------------

          _InfoRow(
            title: "Category",
            value: ticket.category,
          ),

          const Divider(height: 28),

          //--------------------------------------------------------------------
          // Subject
          //--------------------------------------------------------------------

          _InfoRow(
            title: "Subject",
            value: ticket.subject,
          ),

          const Divider(height: 28),

          //--------------------------------------------------------------------
          // Description
          //--------------------------------------------------------------------

          Text(
            "Description",
            style: SupportTextStyles.subtitle,
          ),

          const SizedBox(height: 10),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SupportColors.background,
              borderRadius: SupportRadius.md,
              border: Border.all(
                color: SupportColors.divider,
              ),
            ),
            child: SelectableText(
              ticket.description,
              style: SupportTextStyles.body,
            ),
          ),

          //--------------------------------------------------------------------
          // Attachment Count
          //--------------------------------------------------------------------

          if (ticket.attachments.isNotEmpty) ...[
            const SizedBox(height: 20),

            Row(
              children: [

                const Icon(
                  Icons.attach_file_rounded,
                  color: SupportColors.primary,
                ),

                const SizedBox(width: 8),

                Text(
                  "${ticket.attachments.length} Attachment(s)",
                  style: SupportTextStyles.body,
                ),
              ],
            ),
          ],

          //--------------------------------------------------------------------
          // Booking Number
          //--------------------------------------------------------------------

          if (ticket.bookingNumber != null &&
              ticket.bookingNumber!.isNotEmpty) ...[
            const SizedBox(height: 20),

            Row(
              children: [

                const Icon(
                  Icons.receipt_long_rounded,
                  color: SupportColors.primary,
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    "Related Booking : ${ticket.bookingNumber}",
                    style: SupportTextStyles.body,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.title,
    required this.value,
  });

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [

        Text(
          title,
          style: SupportTextStyles.caption,
        ),

        const SizedBox(height: 6),

        Text(
          value,
          style: SupportTextStyles.subtitle,
        ),
      ],
    );
  }
}