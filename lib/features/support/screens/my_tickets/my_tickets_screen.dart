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
  ConsumerState<MyTicketsScreen> createState() =>
      _MyTicketsScreenState();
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

  void _openTicketDetails(SupportTicketModel ticket,) {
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

    await Future.delayed(
      const Duration(milliseconds: 300),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ticketsAsync =
    ref.watch(userTicketsProvider);

    return Scaffold(
      backgroundColor:
      SupportColors.background,

      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor:
        SupportColors.textPrimary,

        title: const Text(
          'My Support Tickets',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),

        actions: [

          IconButton(
            tooltip: "Refresh",
            onPressed: _refresh,
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),

          IconButton(
            tooltip: "Raise Ticket",
            onPressed: _openCreateTicket,
            icon: const Icon(
              Icons.add_circle_outline_rounded,
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),

      body: ticketsAsync.when(

        loading: () =>
        const Center(
          child: CircularProgressIndicator(),
        ),

        error: (error, stack) =>
            Center(
              child: Padding(
                padding:
                const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize:
                  MainAxisSize.min,
                  children: [

                    const Icon(
                      Icons.error_outline,
                      size: 60,
                      color: Colors.red,
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    Text(
                      error.toString(),
                      textAlign:
                      TextAlign.center,
                    ),

                    const SizedBox(
                      height: 20,
                    ),

                    FilledButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(
                        Icons.refresh,
                      ),
                      label:
                      const Text("Retry"),
                    ),
                  ],
                ),
              ),
            ),

        data: (tickets) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final filteredTickets =
              _controller.applyFilters(tickets);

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
                TicketFilter.inProgress:
                _controller.countByFilter(
                  tickets,
                  TicketFilter.inProgress,
                ),
                TicketFilter.waiting:
                _controller.countByFilter(
                  tickets,
                  TicketFilter.waiting,
                ),
                TicketFilter.resolved:
                _controller.countByFilter(
                  tickets,
                  TicketFilter.resolved,
                ),
                TicketFilter.closed:
                _controller.countByFilter(
                  tickets,
                  TicketFilter.closed,
                ),
              };

              return SafeArea(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    //----------------------------------------------------------
                    // Search
                    //----------------------------------------------------------

                    Padding(
                      padding:
                      const EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        12,
                      ),
                      child: MyTicketsSearch(
                        controller: _controller,
                      ),
                    ),

                    //----------------------------------------------------------
                    // Filter Chips
                    //----------------------------------------------------------

                    MyTicketsFilter(
                      controller: _controller,
                      ticketCounts: ticketCounts,
                    ),

                    const SizedBox(height: 16),

                    //----------------------------------------------------------
                    // Ticket Summary
                    //----------------------------------------------------------

                    Padding(
                      padding:
                      const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      child: Container(
                        padding:
                        const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                          BorderRadius.circular(16),
                          boxShadow:
                          SupportShadows.card,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor:
                              SupportColors.primary
                                  .withOpacity(.10),
                              child: const Icon(
                                Icons.support_agent_rounded,
                                color:
                                SupportColors.primary,
                              ),
                            ),

                            const SizedBox(width: 16),

                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                                children: [
                                  const Text(
                                    "My Tickets",
                                    style:
                                    SupportTextStyles
                                        .heading,
                                  ),

                                  const SizedBox(
                                    height: 4,
                                  ),

                                  Text(
                                    "${filteredTickets.length} ticket(s) found",
                                    style:
                                    SupportTextStyles
                                        .body,
                                  ),
                                ],
                              ),
                            ),

                            Container(
                              padding:
                              const EdgeInsets
                                  .symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration:
                              BoxDecoration(
                                color: SupportColors
                                    .primary
                                    .withOpacity(.10),
                                borderRadius:
                                BorderRadius
                                    .circular(20),
                              ),
                              child: Text(
                                "${filteredTickets.length}",
                                style:
                                const TextStyle(
                                  fontWeight:
                                  FontWeight
                                      .bold,
                                  color:
                                  SupportColors
                                      .primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    //----------------------------------------------------------
                    // Search Result
                    //----------------------------------------------------------

                    if (_controller
                        .searchQuery.isNotEmpty)
                      Padding(
                        padding:
                        const EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          0,
                        ),
                        child: Text(
                          'Showing ${filteredTickets
                              .length} result(s) for "${_controller
                              .searchQuery}"',
                          style:
                          SupportTextStyles
                              .caption,
                        ),
                      ),

                    const SizedBox(height: 16),

                    //----------------------------------------------------------
                    // Part 3
                    //----------------------------------------------------------

                    Expanded(
                      child: MyTicketsList(
                        controller: _controller,
                        onCreateTicket:
                        _openCreateTicket,
                        onTicketTap:
                        _openTicketDetails,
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
