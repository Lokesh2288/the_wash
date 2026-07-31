import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/support_ticket_model.dart';
import '../services/support_ticket_service.dart';


final supportTicketProvider =
StreamProvider.family<SupportTicketModel?, String>(
      (ref, ticketId) {
    return ref
        .read(supportTicketServiceProvider)
        .watchTicket(ticketId);
  },
);

/// ---------------------------------------------------------------------------
/// Service Provider
/// ---------------------------------------------------------------------------

final supportTicketServiceProvider = Provider<SupportTicketService>((ref) {
  return SupportTicketService();
});

/// ---------------------------------------------------------------------------
/// Current User Tickets (Realtime)
/// ---------------------------------------------------------------------------

final userTicketsProvider = StreamProvider<List<SupportTicketModel>>((ref) {
  final service = ref.watch(supportTicketServiceProvider);

  return service.watchUserTickets();
});

/// ---------------------------------------------------------------------------
/// Single Ticket
/// ---------------------------------------------------------------------------

final ticketProvider =
StreamProvider.family<SupportTicketModel?, String>((ref, ticketId) {
  final service = ref.watch(supportTicketServiceProvider);

  return service.watchTicket(ticketId);
});

/// ---------------------------------------------------------------------------
/// Selected Priority
/// ---------------------------------------------------------------------------

final selectedPriorityProvider = StateProvider<SupportTicketPriority>((ref) {
  return SupportTicketPriority.medium;
});

/// ---------------------------------------------------------------------------
/// Selected Category
/// ---------------------------------------------------------------------------

final selectedCategoryProvider = StateProvider<String?>((ref) {
  return null;
});

/// ---------------------------------------------------------------------------
/// Selected Booking
/// ---------------------------------------------------------------------------

final selectedBookingProvider = StateProvider<String?>((ref) {
  return null;
});

/// ---------------------------------------------------------------------------
/// Loading State
/// ---------------------------------------------------------------------------

final ticketLoadingProvider = StateProvider<bool>((ref) => false);

/// ---------------------------------------------------------------------------
/// Submit Ticket Controller
/// ---------------------------------------------------------------------------

class SupportTicketController extends StateNotifier<AsyncValue<void>> {
  SupportTicketController(this._service,) : super(const AsyncData(null));

  final SupportTicketService _service;

  Future<String?> createTicket(SupportTicketModel ticket,) async {
    try {
      state = const AsyncLoading();

      final id = await _service.createTicket(
        ticket: ticket,
      );

      state = const AsyncData(null);

      return id;
    } catch (e, st) {
      state = AsyncError(e, st);
      return null;
    }
  }

  Future<void> updateStatus({
    required String ticketId,
    required SupportTicketStatus status,
  }) async {
    try {
      state = const AsyncLoading();

      await _service.updateTicketStatus(
        ticketId: ticketId,
        status: status,
      );

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> closeTicket(String ticketId,) async {
    try {
      state = const AsyncLoading();

      await _service.closeTicket(ticketId);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> reopenTicket(String ticketId,) async {
    try {
      state = const AsyncLoading();

      await _service.reopenTicket(ticketId);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> assignTicket({
    required String ticketId,
    required String agentUid,
    String? agentName,
    String? agentPhone,
  }) async {
    try {
      state = const AsyncLoading();

      await _service.assignTicket(
        ticketId: ticketId,
        agentUid: agentUid,
        agentName: agentName,
        agentPhone: agentPhone,
      );

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

/// ---------------------------------------------------------------------------
/// Controller Provider
/// ---------------------------------------------------------------------------

final supportTicketControllerProvider =
StateNotifierProvider<SupportTicketController, AsyncValue<void>>((ref) {
  return SupportTicketController(
    ref.watch(supportTicketServiceProvider),
  );
});

/// ---------------------------------------------------------------------------
/// Ticket Count
/// ---------------------------------------------------------------------------

final ticketCountProvider = Provider<int>((ref) {
  final tickets = ref.watch(userTicketsProvider);

  return tickets.maybeWhen(
    data: (list) => list.length,
    orElse: () => 0,
  );
});

/// ---------------------------------------------------------------------------
/// Open Tickets Count
/// ---------------------------------------------------------------------------

final openTicketCountProvider = Provider<int>((ref) {
  final tickets = ref.watch(userTicketsProvider);

  return tickets.maybeWhen(
    data: (list) =>
    list
        .where((e) => e.status == SupportTicketStatus.open)
        .length,
    orElse: () => 0,
  );
});

/// ---------------------------------------------------------------------------
/// Closed Tickets Count
/// ---------------------------------------------------------------------------

final closedTicketCountProvider = Provider<int>((ref) {
  final tickets = ref.watch(userTicketsProvider);

  return tickets.maybeWhen(
    data: (list) =>
    list
        .where((e) => e.status == SupportTicketStatus.closed)
        .length,
    orElse: () => 0,
  );
});
