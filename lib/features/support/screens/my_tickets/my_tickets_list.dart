import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import 'package:the_wash/providers/support_ticket_provider.dart';
import '../../theme/support_theme.dart';
import '../../widgets/ticket_card.dart';
import 'empty_tickets_view.dart';
import 'my_tickets_controller.dart';

class MyTicketsList extends ConsumerWidget {
  const MyTicketsList({
    super.key,
    required this.controller,
    required this.onTicketTap,
    this.onCreateTicket,
    this.onRefresh,
  });

  final MyTicketsController controller;
  final ValueChanged<SupportTicketModel> onTicketTap;
  final VoidCallback? onCreateTicket;
  final Future<void> Function()? onRefresh;

  void _resetFilters() {
    controller.clearSearch();
    controller.changeFilter(TicketFilter.all);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(userTicketsProvider);

    return ticketsAsync.when(
      loading: () =>
      const Center(
        child: CircularProgressIndicator(
          color: SupportColors.primary,
        ),
      ),
      error: (error, stack) =>
          Center(
            child: Padding(
              padding: const EdgeInsets.all(SupportSpacing.lg),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(SupportSpacing.lg),
                decoration: BoxDecoration(
                  color: SupportColors.card,
                  borderRadius: SupportRadius.lg,
                  border: Border.all(
                    color: SupportColors.divider,
                  ),
                  boxShadow: SupportShadows.card,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 64,
                      width: 64,
                      decoration: BoxDecoration(
                        color: SupportColors.danger.withOpacity(0.10),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.error_outline_rounded,
                        size: 34,
                        color: SupportColors.danger,
                      ),
                    ),
                    const SizedBox(height: SupportSpacing.md),
                    const Text(
                      'Unable to load tickets',
                      style: SupportTextStyles.heading,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: SupportSpacing.sm),
                    Text(
                      error.toString(),
                      style: SupportTextStyles.body,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: SupportSpacing.lg),
                    FilledButton.icon(
                      onPressed: onRefresh ?? controller.refresh,
                      style: FilledButton.styleFrom(
                        backgroundColor: SupportColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: SupportSpacing.lg,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: SupportRadius.md,
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text(
                        'Retry',
                        style: SupportTextStyles.button,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      data: (tickets) {
        final filteredTickets = controller.applyFilters(tickets);
        final hasActiveFilter = controller.searchQuery.isNotEmpty ||
            controller.selectedFilter != TicketFilter.all;

        if (filteredTickets.isEmpty) {
          return EmptyTicketsView(
            isSearchResult: hasActiveFilter,
            onCreateTicket: onCreateTicket,
            onClearFilters: _resetFilters,
          );
        }

        return RefreshIndicator(
          color: SupportColors.primary,
          onRefresh: onRefresh ?? controller.refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(
              left: SupportSpacing.md,
              right: SupportSpacing.md,
              top: SupportSpacing.xs,
              bottom: SupportSpacing.lg,
            ),
            itemCount: filteredTickets.length,
            separatorBuilder: (_, __) =>
            const SizedBox(
              height: SupportSpacing.sm + 4,
            ),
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