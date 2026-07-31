import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import 'package:the_wash/providers/support_ticket_provider.dart';
import '../../widgets/ticket_card.dart';
import 'empty_tickets_view.dart';
import 'my_tickets_controller.dart';

class MyTicketsList extends ConsumerWidget {
  const MyTicketsList({
    super.key,
    required this.controller,
    required this.onTicketTap,
    this.onCreateTicket,
  });

  final MyTicketsController controller;
  final ValueChanged<SupportTicketModel> onTicketTap;
  final VoidCallback? onCreateTicket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(userTicketsProvider);

    return ticketsAsync.when(
      loading: () =>
      const Center(
        child: CircularProgressIndicator(),
      ),

      error: (error, stack) =>
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 64,
                    color: Colors.red,
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Unable to load tickets',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  FilledButton.icon(
                    onPressed: () => controller.refresh(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),

      data: (tickets) {
        final filteredTickets =
        controller.applyFilters(tickets);

        if (filteredTickets.isEmpty) {
          return EmptyTicketsView(
            isSearchResult:
            controller.searchQuery.isNotEmpty ||
                controller.selectedFilter !=
                    TicketFilter.all,
            onCreateTicket: onCreateTicket,
          );
        }

        return RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: 24,
            ),
            itemCount: filteredTickets.length,
            separatorBuilder: (_, __) =>
            const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final ticket = filteredTickets[index];

              return TicketCard(
                ticket: ticket,
                onTap: () => onTicketTap(ticket),
              );
            },
          ),
        );
      },
    );
  }
}