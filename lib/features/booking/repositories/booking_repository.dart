import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/booking.dart';

class BookingRepository {

  final ApiClient api;

  BookingRepository(this.api);

  Future<List<Booking>> getBookings() async {
    final response =
    await api.get(ApiEndpoints.bookings);

    return (response.data["data"] as List)
        .map((e) => Booking.fromJson(e))
        .toList();
  }
}