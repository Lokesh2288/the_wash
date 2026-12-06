import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/models/support_category_model.dart';
import 'package:the_wash/providers/booking_provider.dart';
import 'package:the_wash/providers/support_category_provider.dart';
import '../../theme/support_theme.dart';
import '../../utils/support_validators.dart';
import '../../widgets/booking_selector.dart';
import '../../widgets/category_selector.dart';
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
    final bookings = ref.watch(userBookingsProvider);

    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category & Booking card
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionHeader(
                  icon: Icons.category_rounded,
                  title: 'Issue Category & Booking',
                  subtitle: 'Select a category and link a booking if applicable',
                ),
                const SizedBox(height: SupportSpacing.md),
                categories.when(
                  loading: () =>
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: SupportSpacing.md),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: SupportColors.primary,
                      ),
                    ),
                  ),
                  error: (_, __) =>
                      Text(
                        'Unable to load categories right now.',
                        style: SupportTextStyles.body.copyWith(
                          color: SupportColors.danger,
                        ),
                      ),
                  data: (list) {
                    return CategorySelector(
                      categories: list
                          .map(
                            (e) =>
                            SupportCategory(
                              id: e.id,
                              name: e.name,
                              icon: e.icon,
                              color: e.colorValue,
                            ),
                      )
                          .toList(),
                      selectedCategory: selectedCategory != null
                          ? SupportCategory(
                        id: selectedCategory.id,
                        name: selectedCategory.name,
                        icon: selectedCategory.icon,
                        color: selectedCategory.colorValue,
                      )
                          : null,
                      validator: (cat) {
                        SupportCategoryModel? matched;
                        if (cat != null) {
                          for (final item in list) {
                            if (item.id == cat.id) {
                              matched = item;
                              break;
                            }
                          }
                        }
                        return SupportValidators.validateCategory(
                          matched ?? selectedCategory,
                        );
                      },
                      onSelected: (cat) {
                        final original =
                        list.firstWhere((e) => e.id == cat.id);
                        controller.onCategorySelected(original);
                      },
                    );
                  },
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: SupportSpacing.md),
                  child: Divider(
                    height: 1,
                    color: SupportColors.divider,
                  ),
                ),
                bookings.when(
                  loading: () =>
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: SupportSpacing.sm),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: SupportColors.primary,
                      ),
                    ),
                  ),
                  error: (error, stack) =>
                      Text(
                        error.toString(),
                        style: SupportTextStyles.body.copyWith(
                          color: SupportColors.danger,
                        ),
                      ),
                  data: (list) {
                    BookingItem? selectedBookingItem;
                    if (controller.bookingId != null) {
                      try {
                        final match = list.firstWhere(
                              (e) => e.id == controller.bookingId,
                        );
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
                          .map(
                            (e) =>
                            BookingItem(
                              id: e.id,
                              bookingNumber: e.bookingNumber,
                              serviceName: e.serviceName,
                              serviceDate: e.serviceDate,
                              status: e.status.name,
                            ),
                      )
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
              ],
            ),
          ),

          const SizedBox(height: SupportSpacing.md),

          // Subject & Description card
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionHeader(
                  icon: Icons.edit_note_rounded,
                  title: 'Ticket Details',
                  subtitle: 'Provide a clear summary and relevant context',
                ),
                const SizedBox(height: SupportSpacing.md),
                TicketSubjectField(
                  controller: controller.subjectController,
                ),
                const SizedBox(height: SupportSpacing.lg),
                TicketDescriptionField(
                  controller: controller.descriptionController,
                ),
              ],
            ),
          ),

          const SizedBox(height: SupportSpacing.lg),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: SupportSpacing.card,
      decoration: BoxDecoration(
        color: SupportColors.card,
        borderRadius: SupportRadius.md,
        border: Border.all(
          color: SupportColors.divider,
          width: 1,
        ),
        boxShadow: SupportShadows.card,
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: SupportColors.primary,
        ),
        const SizedBox(width: SupportSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: SupportTextStyles.subtitle,
              ),
              Text(
                subtitle,
                style: SupportTextStyles.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}