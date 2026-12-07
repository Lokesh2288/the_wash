import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import 'package:the_wash/providers/support_ticket_provider.dart';
import '../../theme/support_theme.dart';
import '../create_ticket/create_ticket_screen.dart';
import '../ticket_details/ticket_details_screen.dart';
import 'my_tickets_controller.dart';
import 'my_tickets_filter.dart';
import 'my_tickets_list.dart';
import 'my_tickets_search.dart';

class MyTicketsScreen extends ConsumerStatefulWidget {
  const MyTicketsScreen({
    super.key,
  });

  @override
  ConsumerState<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends ConsumerState<MyTicketsScreen> {
  late final MyTicketsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MyTicketsController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  //---------------------------------------------------------------------------
  // Navigation
  //---------------------------------------------------------------------------

  void _openCreateTicket() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateTicketScreen(),
      ),
    );
  }

  void _openTicketDetails(SupportTicketModel ticket) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TicketDetailsScreen(
              ticketId: ticket.id,
            ),
      ),
    );
  }

  //---------------------------------------------------------------------------
  // Refresh
  //---------------------------------------------------------------------------

  Future<void> _refresh() async {
    ref.invalidate(userTicketsProvider);
    await Future.delayed(const Duration(milliseconds: 300));
  }

  @override
  Widget build(BuildContext context) {
    final ticketsAsync = ref.watch(userTicketsProvider);

    return Scaffold(
      backgroundColor: SupportColors.background,
      appBar: AppBar(
        backgroundColor: SupportColors.card,
        foregroundColor: SupportColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: const Text(
          'My Support Tickets',
          style: SupportTextStyles.heading,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: SupportColors.divider,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: SupportSpacing.sm),
            child: IconButton(
              tooltip: 'Raise Ticket',
              onPressed: _openCreateTicket,
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                color: SupportColors.primary,
              ),
            ),
          ),
        ],
      ),
      body: ticketsAsync.when(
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
                        onPressed: _refresh,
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
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final filteredTickets = _controller.applyFilters(tickets);

              final ticketCounts = {
                TicketFilter.all: tickets.length,
                TicketFilter.open: _controller.countByFilter(
                  tickets,
                  TicketFilter.open,
                ),
                TicketFilter.assigned: _controller.countByFilter(
                  tickets,
                  TicketFilter.assigned,
                ),
                TicketFilter.inProgress: _controller.countByFilter(
                  tickets,
                  TicketFilter.inProgress,
                ),
                TicketFilter.waiting: _controller.countByFilter(
                  tickets,
                  TicketFilter.waiting,
                ),
                TicketFilter.resolved: _controller.countByFilter(
                  tickets,
                  TicketFilter.resolved,
                ),
                TicketFilter.closed: _controller.countByFilter(
                  tickets,
                  TicketFilter.closed,
                ),
              };

              return SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        SupportSpacing.md,
                        SupportSpacing.md,
                        SupportSpacing.md,
                        SupportSpacing.sm + 4,
                      ),
                      child: MyTicketsSearch(
                        controller: _controller,
                      ),
                    ),

                    // Filter Chips
                    MyTicketsFilter(
                      controller: _controller,
                      ticketCounts: ticketCounts,
                    ),

                    const SizedBox(height: SupportSpacing.sm + 4),

                    // Summary Card
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SupportSpacing.md,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SupportSpacing.md,
                          vertical: SupportSpacing.sm + 6,
                        ),
                        decoration: BoxDecoration(
                          color: SupportColors.card,
                          borderRadius: SupportRadius.md,
                          border: Border.all(
                            color: SupportColors.divider,
                          ),
                          boxShadow: SupportShadows.card,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: SupportColors.primary.withOpacity(0.10),
                                borderRadius: SupportRadius.sm,
                              ),
                              child: const Icon(
                                Icons.confirmation_number_rounded,
                                color: SupportColors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: SupportSpacing.sm + 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Support Requests',
                                    style: SupportTextStyles.subtitle.copyWith(
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _controller.searchQuery.isNotEmpty
                                        ? '${filteredTickets
                                        .length} match(es) for "${_controller
                                        .searchQuery}"'
                                        : '${filteredTickets
                                        .length} ticket(s) in view',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SupportTextStyles.caption.copyWith(
                                      color: SupportColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: SupportSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: SupportColors.primary.withOpacity(0.10),
                                borderRadius: SupportRadius.xl,
                              ),
                              child: Text(
                                '${filteredTickets.length}',
                                style: SupportTextStyles.subtitle.copyWith(
                                  fontSize: 14,
                                  color: SupportColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: SupportSpacing.sm + 4),

                    // Ticket List
                    Expanded(
                      child: MyTicketsList(
                        controller: _controller,
                        onCreateTicket: _openCreateTicket,
                        onTicketTap: _openTicketDetails,
                        onRefresh: _refresh,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}