import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/booking.dart';
import '../repositories/booking_repository.dart';
import '../../../core/network/api_client.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final bookingRepositoryProvider =
Provider<BookingRepository>((ref) {
  return BookingRepository(
    ref.read(apiClientProvider),
  );
});

final bookingsProvider =
FutureProvider<List<Booking>>((ref) async {
  return ref
      .read(bookingRepositoryProvider)
      .getBookings();
});