import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/models/booking_model.dart';
import 'package:the_wash/models/support_category_model.dart';
import 'package:the_wash/models/support_ticket_model.dart';
import 'package:the_wash/providers/booking_provider.dart';
import 'package:the_wash/providers/support_category_provider.dart';
import 'package:the_wash/providers/support_ticket_provider.dart';
import '../../theme/support_theme.dart';
import '../../widgets/booking_selector.dart';
import '../../widgets/category_selector.dart';
import '../../widgets/priority_selector.dart';
import '../../widgets/ticket_description_field.dart';
import '../../widgets/ticket_subject_field.dart';
import 'create_ticket_controller.dart';

class CreateTicketForm extends ConsumerWidget {
  const CreateTicketForm({
    super.key,
    required this.controller,
  });

  final CreateTicketController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(supportCategoriesProvider);
    final selectedCategory = ref.watch(selectedSupportCategoryProvider);
    final priority = ref.watch(selectedPriorityProvider);
    final bookings = ref.watch(userBookingsProvider);

    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //-------------------------------------------------------
          // Booking
          //-------------------------------------------------------
          bookings.when(
            loading: () =>
            const Center(
              child: CircularProgressIndicator(),
            ),
            error: (error, stack) {
              return Text(
                error.toString(),
                style: const TextStyle(color: Colors.green),
              );
            },
            data: (list) {
              BookingItem? selectedBookingItem;
              if (controller.bookingId != null) {
                try {
                  final match = list.firstWhere((e) =>
                  e.id == controller.bookingId);
                  selectedBookingItem = BookingItem(
                    id: match.id,
                    bookingNumber: match.bookingNumber,
                    serviceName: match.serviceName,
                    serviceDate: match.serviceDate,
                    status: match.status.name,
                  );
                } catch (_) {
                  selectedBookingItem = null;
                }
              }

              return BookingSelector(
                bookings: list
                    .map((e) =>
                    BookingItem(
                      id: e.id,
                      bookingNumber: e.bookingNumber,
                      serviceName: e.serviceName,
                      serviceDate: e.serviceDate,
                      status: e.status.name,
                    ))
                    .toList(),
                selectedBooking: selectedBookingItem,
                bookingLocked: controller.bookingId != null,
                onChanged: (booking) {
                  controller.bookingId = booking?.id;
                  controller.bookingNumber = booking?.bookingNumber;
                },
              );
            },
          ),

          const SizedBox(height: 24),

          //-------------------------------------------------------
          // Category
          //-------------------------------------------------------
          const Text(
            "Issue Category",
            style: SupportTextStyles.heading,
          ),

          const SizedBox(height: 12),

          categories.when(
            loading: () =>
            const Center(
              child: CircularProgressIndicator(),
            ),
            error: (_, __) => const SizedBox(),
            data: (list) {
              return CategorySelector(
                categories: list
                    .map((e) =>
                    SupportCategory(
                      id: e.id,
                      name: e.name,
                      icon: e.icon,
                      color: e.colorValue,
                    ))
                    .toList(),
                selectedCategory: selectedCategory != null
                    ? SupportCategory(
                  id: selectedCategory.id,
                  name: selectedCategory.name,
                  icon: selectedCategory.icon,
                  color: selectedCategory.colorValue,
                )
                    : null,
                onSelected: (cat) {
                  final original = list.firstWhere((e) => e.id == cat.id);
                  controller.onCategorySelected(original);
                },
              );
            },
          ),

          const SizedBox(height: 24),

          //-------------------------------------------------------
          // Priority
          //-------------------------------------------------------
          PrioritySelector(
            selectedPriority: priority,
            onChanged: (value) {
              ref
                  .read(selectedPriorityProvider.notifier)
                  .state = value;
            },
          ),

          const SizedBox(height: 24),

          //-------------------------------------------------------
          // Subject
          //-------------------------------------------------------
          TicketSubjectField(
            controller: controller.subjectController,
          ),

          const SizedBox(height: 24),

          //-------------------------------------------------------
          // Description
          //-------------------------------------------------------
          TicketDescriptionField(
            controller: controller.descriptionController,
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
