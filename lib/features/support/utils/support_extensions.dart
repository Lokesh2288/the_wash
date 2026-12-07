import 'package:flutter/material.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import '../theme/support_theme.dart';

/// ============================================================================
/// Ticket Status Extension
/// ============================================================================

extension SupportTicketStatusExtension on SupportTicketStatus {
  String get title {
    switch (this) {
      case SupportTicketStatus.open:
        return 'Open';

      case SupportTicketStatus.assigned:
        return 'Assigned';

      case SupportTicketStatus.inProgress:
        return 'In Progress';

      case SupportTicketStatus.waitingForCustomer:
        return 'Waiting for Customer';

      case SupportTicketStatus.resolved:
        return 'Resolved';

      case SupportTicketStatus.closed:
        return 'Closed';
    }
  }

  Color get color {
    switch (this) {
      case SupportTicketStatus.open:
        return SupportColors.open;

      case SupportTicketStatus.assigned:
        return SupportColors.assigned;

      case SupportTicketStatus.inProgress:
        return SupportColors.inProgress;

      case SupportTicketStatus.waitingForCustomer:
        return SupportColors.waiting;

      case SupportTicketStatus.resolved:
        return SupportColors.resolved;

      case SupportTicketStatus.closed:
        return SupportColors.closed;
    }
  }

  IconData get icon {
    switch (this) {
      case SupportTicketStatus.open:
        return Icons.fiber_new_rounded;

      case SupportTicketStatus.assigned:
        return Icons.assignment_ind_rounded;

      case SupportTicketStatus.inProgress:
        return Icons.autorenew_rounded;

      case SupportTicketStatus.waitingForCustomer:
        return Icons.hourglass_top_rounded;

      case SupportTicketStatus.resolved:
        return Icons.verified_rounded;

      case SupportTicketStatus.closed:
        return Icons.check_circle_rounded;
    }
  }

  bool get isClosed => this == SupportTicketStatus.closed;

  bool get isResolved => this == SupportTicketStatus.resolved;

  bool get isOpen => this == SupportTicketStatus.open;

  bool get canChat =>
      this != SupportTicketStatus.closed;

  bool get canClose =>
      this != SupportTicketStatus.closed;

  bool get canReopen =>
      this == SupportTicketStatus.closed;
}

/// ============================================================================
/// Ticket Priority Extension
/// ============================================================================

extension SupportTicketPriorityExtension on SupportTicketPriority {
  String get title {
    switch (this) {
      case SupportTicketPriority.low:
        return 'Low';

      case SupportTicketPriority.medium:
        return 'Medium';

      case SupportTicketPriority.high:
        return 'High';

      case SupportTicketPriority.critical:
        return 'Critical';
    }
  }

  Color get color {
    switch (this) {
      case SupportTicketPriority.low:
        return SupportColors.low;

      case SupportTicketPriority.medium:
        return SupportColors.medium;

      case SupportTicketPriority.high:
        return SupportColors.high;

      case SupportTicketPriority.critical:
        return SupportColors.critical;
    }
  }

  IconData get icon {
    switch (this) {
      case SupportTicketPriority.low:
        return Icons.keyboard_arrow_down_rounded;

      case SupportTicketPriority.medium:
        return Icons.remove_rounded;

      case SupportTicketPriority.high:
        return Icons.keyboard_arrow_up_rounded;

      case SupportTicketPriority.critical:
        return Icons.priority_high_rounded;
    }
  }

  bool get isCritical =>
      this == SupportTicketPriority.critical;

  bool get isHigh =>
      this == SupportTicketPriority.high;
}

/// ============================================================================
/// Ticket Helpers
/// ============================================================================

extension SupportTicketModelExtension on SupportTicketModel {
  bool get isClosed =>
      status == SupportTicketStatus.closed;

  bool get isResolved =>
      status == SupportTicketStatus.resolved;

  bool get hasBooking =>
      bookingId != null && bookingId!.isNotEmpty;

  bool get hasAttachments =>
      attachments.isNotEmpty;
}