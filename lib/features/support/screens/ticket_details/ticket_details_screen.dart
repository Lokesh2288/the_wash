import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/models/support_ticket_model.dart';

import 'package:the_wash/providers/support_ticket_provider.dart';

import 'widgets/ticket_info_card.dart';
import 'widgets/booking_info_card.dart';
import 'widgets/status_timeline_card.dart';
import 'widgets/support_updates_card.dart';
import 'widgets/attachment_card.dart';
import 'widgets/ticket_actions_card.dart';

class TicketDetailsScreen extends ConsumerStatefulWidget {
  final String ticketId;

  const TicketDetailsScreen({
    super.key,
    required this.ticketId,
  });

  @override
  ConsumerState<TicketDetailsScreen> createState() =>
      _TicketDetailsScreenState();
}

class _TicketDetailsScreenState extends ConsumerState<TicketDetailsScreen> {

  @override
  Widget build(BuildContext context) {
    final ticketAsync = ref.watch(
      supportTicketProvider(widget.ticketId),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text("Ticket Details",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
        backgroundColor: const Color(0xFFF2F2F2),
        elevation: 0,
        centerTitle: true,
      ),

      body: ticketAsync.when(
        data: (ticket) {
          if (ticket == null) {
            return const Center(
              child: Text(
                "Ticket not found",
              ),
            );
          }

          return _buildBody(ticket);
        },

        loading: () =>
        const Center(
          child:
          CircularProgressIndicator(),
        ),

        error: (e, st) =>
            Center(
              child: Text(e.toString()),
            ),
      ),
    );
  }

  Widget _buildBody(SupportTicketModel ticket,) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [

          TicketInfoCard(
            ticket: ticket,
          ),

          const SizedBox(height: 16),

          BookingInfoCard(
            bookingId: ticket.bookingId,
          ),

          const SizedBox(height: 16),

          StatusTimelineCard(
            ticket: ticket,
          ),

          const SizedBox(height: 16),

          SupportUpdatesCard(
            ticketId: ticket.id,
          ),

          const SizedBox(height: 16),

          AttachmentCard(
            ticketId: ticket.id,
          ),

          const SizedBox(height: 24),

          TicketActionsCard(
            ticket: ticket,
            onClose: () => _closeTicket(ticket),
            onReopen: () => _reopenTicket(ticket),
          ),
        ],
      ),
    );
  }

  Future<void> _closeTicket(SupportTicketModel ticket,) async {
    await ref
        .read(supportTicketServiceProvider)
        .closeTicket(ticket.id);
  }

  Future<void> _reopenTicket(SupportTicketModel ticket,) async {
    await ref
        .read(supportTicketServiceProvider)
        .reopenTicket(ticket.id);
  }
}