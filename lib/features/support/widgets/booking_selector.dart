import 'package:flutter/material.dart';

import '../theme/support_theme.dart';

/// Replace this with your actual BookingModel
class BookingItem {
  final String id;
  final String bookingNumber;
  final String serviceName;
  final DateTime serviceDate;
  final String status;

  const BookingItem({
    required this.id,
    required this.bookingNumber,
    required this.serviceName,
    required this.serviceDate,
    required this.status,
  });
}

class BookingSelector extends StatelessWidget {
  final List<BookingItem> bookings;
  final BookingItem? selectedBooking;
  final ValueChanged<BookingItem?> onChanged;

  /// If opened from Booking Details
  final bool bookingLocked;

  const BookingSelector({
    super.key,
    required this.bookings,
    required this.selectedBooking,
    required this.onChanged,
    this.bookingLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Related Booking',
              style: SupportTextStyles.subtitle,
            ),
            const SizedBox(width: SupportSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: SupportColors.background,
                borderRadius: SupportRadius.xs,
              ),
              child: Text(
                bookingLocked ? 'Linked' : 'Optional',
                style: SupportTextStyles.caption.copyWith(
                  color: SupportColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: SupportSpacing.sm),
        if (bookingLocked && selectedBooking != null)
          _BookingCard(
            booking: selectedBooking!,
            locked: true,
          )
        else
          DropdownButtonFormField<BookingItem>(
            value: selectedBooking,
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: SupportColors.textSecondary,
            ),
            decoration: InputDecoration(
              hintText: 'Select a booking (optional)',
              hintStyle: SupportTextStyles.body.copyWith(
                color: SupportColors.textHint,
              ),
              prefixIcon: const Icon(
                Icons.calendar_today_rounded,
                size: 20,
                color: SupportColors.primary,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: SupportSpacing.md,
                vertical: 14,
              ),
              filled: true,
              fillColor: SupportColors.card,
              border: OutlineInputBorder(
                borderRadius: SupportRadius.md,
                borderSide: const BorderSide(
                  color: SupportColors.divider,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: SupportRadius.md,
                borderSide: const BorderSide(
                  color: SupportColors.divider,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: SupportRadius.md,
                borderSide: const BorderSide(
                  color: SupportColors.primary,
                  width: 1.75,
                ),
              ),
            ),
            items: bookings.map((booking) {
              return DropdownMenuItem<BookingItem>(
                value: booking,
                child: Text(
                  '${booking.bookingNumber} • ${booking.serviceName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportTextStyles.body.copyWith(
                    color: SupportColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        if (selectedBooking != null && !bookingLocked) ...[
          const SizedBox(height: SupportSpacing.sm + 4),
          _BookingCard(
            booking: selectedBooking!,
            locked: false,
          ),
        ],
      ],
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingItem booking;
  final bool locked;

  const _BookingCard({
    required this.booking,
    required this.locked,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        '${booking.serviceDate.day.toString().padLeft(2, '0')}/${booking
        .serviceDate.month.toString().padLeft(2, '0')}/${booking.serviceDate
        .year}';

    return Container(
      padding: const EdgeInsets.all(SupportSpacing.sm + 6),
      decoration: BoxDecoration(
        color: locked
            ? SupportColors.background.withOpacity(0.75)
            : SupportColors.primary.withOpacity(0.05),
        borderRadius: SupportRadius.md,
        border: Border.all(
          color: locked
              ? SupportColors.divider
              : SupportColors.primary.withOpacity(0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: SupportColors.primary.withOpacity(0.12),
              borderRadius: SupportRadius.sm,
            ),
            child: const Icon(
              Icons.local_car_wash_rounded,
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
                  booking.serviceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportTextStyles.subtitle.copyWith(fontSize: 14.5),
                ),
                const SizedBox(height: 2),
                Text(
                  '${booking.bookingNumber} • $formattedDate',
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
              horizontal: 10,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: SupportColors.primary.withOpacity(0.12),
              borderRadius: SupportRadius.xl,
            ),
            child: Text(
              booking.status,
              style: SupportTextStyles.caption.copyWith(
                color: SupportColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}