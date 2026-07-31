import 'package:flutter/material.dart';

import 'package:the_wash/models/support_ticket_model.dart';

enum TicketFilter {
  all,
  open,
  assigned,
  inProgress,
  waiting,
  resolved,
  closed,
}

class MyTicketsController extends ChangeNotifier {
  final searchController = TextEditingController();

  TicketFilter _selectedFilter = TicketFilter.all;

  TicketFilter get selectedFilter => _selectedFilter;

  String _searchQuery = '';

  String get searchQuery => _searchQuery;

  //---------------------------------------------------------------------------
  // Filter
  //---------------------------------------------------------------------------

  void changeFilter(TicketFilter filter) {
    if (_selectedFilter == filter) return;

    _selectedFilter = filter;
    notifyListeners();
  }

  //---------------------------------------------------------------------------
  // Search
  //---------------------------------------------------------------------------

  void updateSearch(String value) {
    _searchQuery = value.trim().toLowerCase();
    notifyListeners();
  }

  //---------------------------------------------------------------------------
  // Clear Search
  //---------------------------------------------------------------------------

  void clearSearch() {
    searchController.clear();
    _searchQuery = '';
    notifyListeners();
  }

  //---------------------------------------------------------------------------
  // Refresh
  //---------------------------------------------------------------------------

  Future<void> refresh() async {
    notifyListeners();
  }

  //---------------------------------------------------------------------------
  // Filter Tickets
  //---------------------------------------------------------------------------

  List<SupportTicketModel> applyFilters(List<SupportTicketModel> tickets,) {
    Iterable<SupportTicketModel> filtered = tickets;

    // Status filter
    switch (_selectedFilter) {
      case TicketFilter.all:
        break;

      case TicketFilter.open:
        filtered = filtered.where(
              (e) => e.status == SupportTicketStatus.open,
        );
        break;

      case TicketFilter.assigned:
        filtered = filtered.where(
              (e) => e.status == SupportTicketStatus.assigned,
        );
        break;

      case TicketFilter.inProgress:
        filtered = filtered.where(
              (e) => e.status == SupportTicketStatus.inProgress,
        );
        break;

      case TicketFilter.waiting:
        filtered = filtered.where(
              (e) =>
          e.status ==
              SupportTicketStatus.waitingForCustomer,
        );
        break;

      case TicketFilter.resolved:
        filtered = filtered.where(
              (e) => e.status == SupportTicketStatus.resolved,
        );
        break;

      case TicketFilter.closed:
        filtered = filtered.where(
              (e) => e.status == SupportTicketStatus.closed,
        );
        break;
    }

    // Search
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((ticket) {
        return ticket.ticketNumber
            .toLowerCase()
            .contains(_searchQuery) ||
            ticket.subject
                .toLowerCase()
                .contains(_searchQuery) ||
            ticket.description
                .toLowerCase()
                .contains(_searchQuery) ||
            (ticket.bookingNumber ?? '')
                .toLowerCase()
                .contains(_searchQuery) ||
            ticket.category
                .toLowerCase()
                .contains(_searchQuery);
      });
    }

    final list = filtered.toList();

    list.sort((a, b) {
      final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
      final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
      return bTime.compareTo(aTime);
    });

    return list;
  }

  //---------------------------------------------------------------------------
  // Count
  //---------------------------------------------------------------------------

  int countByFilter(List<SupportTicketModel> tickets,
      TicketFilter filter,) {
    switch (filter) {
      case TicketFilter.all:
        return tickets.length;

      case TicketFilter.open:
        return tickets
            .where(
              (e) => e.status == SupportTicketStatus.open,
        )
            .length;

      case TicketFilter.assigned:
        return tickets
            .where(
              (e) =>
          e.status ==
              SupportTicketStatus.assigned,
        )
            .length;

      case TicketFilter.inProgress:
        return tickets
            .where(
              (e) =>
          e.status ==
              SupportTicketStatus.inProgress,
        )
            .length;

      case TicketFilter.waiting:
        return tickets
            .where(
              (e) =>
          e.status ==
              SupportTicketStatus.waitingForCustomer,
        )
            .length;

      case TicketFilter.resolved:
        return tickets
            .where(
              (e) =>
          e.status ==
              SupportTicketStatus.resolved,
        )
            .length;

      case TicketFilter.closed:
        return tickets
            .where(
              (e) =>
          e.status ==
              SupportTicketStatus.closed,
        )
            .length;
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}