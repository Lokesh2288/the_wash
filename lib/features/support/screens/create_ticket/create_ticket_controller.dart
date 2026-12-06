import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import 'package:the_wash/models/support_category_model.dart';
import 'package:the_wash/providers/support_category_provider.dart';
import 'package:the_wash/providers/support_ticket_provider.dart';
import 'package:the_wash/providers/support_provider.dart';
import '../../utils/support_validators.dart';

class SubmitTicketResult {
  final String ticketId;
  final String ticketNumber;

  const SubmitTicketResult({
    required this.ticketId,
    required this.ticketNumber,
  });
}

class CreateTicketController {
  CreateTicketController({
    required this.ref,
    this.bookingId,
    this.bookingNumber,
  });

  final WidgetRef ref;

  String? bookingId;
  String? bookingNumber;

  //--------------------------------------------------------------------------
  // Text Controllers
  //--------------------------------------------------------------------------

  final subjectController = TextEditingController();
  final descriptionController = TextEditingController();

  //--------------------------------------------------------------------------

  final formKey = GlobalKey<FormState>();

  //--------------------------------------------------------------------------

  bool validate(BuildContext context) {
    final form = formKey.currentState;

    if (form == null) {
      return false;
    }

    if (!form.validate()) {
      return false;
    }

    final category = ref.read(selectedSupportCategoryProvider);
    final error = SupportValidators.validateCategory(category);

    if (error != null) {
      SupportValidators.showValidationError(
        context,
        error,
      );
      return false;
    }

    return true;
  }

  //--------------------------------------------------------------------------

  String _defaultSubject(String key) {
    switch (key) {
      case 'booking':
        return 'Booking issue';
      case 'payment':
        return 'Payment issue';
      case 'refund':
        return 'Refund request';
      case 'technician':
        return 'Technician issue';
      case 'invoice':
        return 'Invoice request';
      case 'service':
        return 'Service quality issue';
      case 'reminder':
        return 'Service reminder issue';
      case 'offer':
        return 'Offer or promo issue';
      case 'account':
        return 'Account issue';
      case 'app':
        return 'App issue';
      default:
        return '';
    }
  }

  SupportTicketPriority _defaultPriorityForCategory(String key) {
    switch (key) {
      case 'payment':
      case 'refund':
      case 'technician':
        return SupportTicketPriority.high;
      case 'booking':
      case 'service':
        return SupportTicketPriority.medium;
      default:
        return SupportTicketPriority.low;
    }
  }

  Future<SubmitTicketResult?> submitTicket(BuildContext context) async {
    final category = ref.read(selectedSupportCategoryProvider);

    if (category == null) {
      return null;
    }

    final priority = _defaultPriorityForCategory(category.key);

    final ticket = SupportTicketModel.empty().copyWith(
      bookingId: bookingId,
      bookingNumber: bookingNumber,
      category: category.key,
      categoryName: category.name,
      subject: subjectController.text.trim(),
      description: descriptionController.text.trim(),
      priority: priority,
      status: SupportTicketStatus.open,
    );

    final controller = ref.read(
      supportTicketControllerProvider.notifier,
    );

    final ticketId = await controller.createTicket(ticket);

    if (ticketId == null) {
      return null;
    }

    final createdTicket = await ref
        .read(
      supportTicketServiceProvider,
    )
        .getTicket(ticketId);

    if (createdTicket == null) {
      return null;
    }

    return SubmitTicketResult(
      ticketId: createdTicket.id,
      ticketNumber: createdTicket.ticketNumber,
    );
  }

  //--------------------------------------------------------------------------

  void onCategorySelected(SupportCategoryModel category) {
    ref
        .read(selectedSupportCategoryProvider.notifier)
        .state = category;

    // Don't overwrite if the user has already typed something.
    if (subjectController.text
        .trim()
        .isNotEmpty) {
      return;
    }

    subjectController.text = _defaultSubject(category.key);
  }

  void clear() {
    subjectController.clear();
    descriptionController.clear();

    ref
        .read(selectedSupportCategoryProvider.notifier)
        .state = null;
  }

  //--------------------------------------------------------------------------

  void dispose() {
    subjectController.dispose();
    descriptionController.dispose();
  }
}