class Booking {
  final String id;
  final String bookingNumber;
  final String serviceId;
  final String serviceName;
  final String status;
  final DateTime serviceDate;
  final String timeSlot;
  final double totalAmount;

  Booking({
    required this.id,
    required this.bookingNumber,
    required this.serviceId,
    required this.serviceName,
    required this.status,
    required this.serviceDate,
    required this.timeSlot,
    required this.totalAmount,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json["id"],
      bookingNumber: json["bookingId"] ?? "",
      serviceId: json["serviceId"] ?? "",
      serviceName: json["serviceName"] ?? "",
      status: json["status"] ?? "",
      serviceDate: DateTime.parse(json["serviceDate"]),
      timeSlot: json["timeSlot"] ?? "",
      totalAmount: (json["totalAmount"] ?? 0).toDouble(),
    );
  }
}