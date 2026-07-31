import 'package:flutter/material.dart';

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
    const primary = Color(0xFFFF8A00);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Related Booking",
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),

        const SizedBox(height: 8),

        if (bookingLocked && selectedBooking != null)
          _BookingCard(
            booking: selectedBooking!,
            enabled: false,
          )
        else
          DropdownButtonFormField<BookingItem>(
            value: selectedBooking,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: "Select Booking (Optional)",
              prefixIcon: const Icon(
                Icons.calendar_today_rounded,
                color: primary,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: primary,
                  width: 2,
                ),
              ),
            ),
            items: bookings.map((booking) {
              return DropdownMenuItem(
                value: booking,
                child: Text(
                  "${booking.bookingNumber} • ${booking.serviceName}",
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: onChanged,
          ),

        if (selectedBooking != null && !bookingLocked) ...[
          const SizedBox(height: 12),
          _BookingCard(
            booking: selectedBooking!,
            enabled: true,
          ),
        ],
      ],
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingItem booking;
  final bool enabled;

  const _BookingCard({
    required this.booking,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    const orange = Color(0xFFFF8A00);

    return Opacity(
      opacity: enabled ? 1 : .85,
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: orange.withOpacity(.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_car_wash_rounded,
                  color: orange,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.serviceName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      booking.bookingNumber,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      "${booking.serviceDate.day}/${booking.serviceDate
                          .month}/${booking.serviceDate.year}",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: orange.withOpacity(.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  booking.status,
                  style: const TextStyle(
                    color: orange,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}