class BookingData {
  String? serviceId;
  String? serviceName;

  String? packageId;
  Map<String, dynamic>? packageData;

  List<String> addons = [];

  DateTime? date;
  String? slot;

  Map<String, dynamic>? address;

  BookingData({
    this.serviceId,
    this.serviceName,
    this.packageId,
    this.packageData,
    List<String>? addons,
    this.date,
    this.slot,
    this.address,
  }) {
    this.addons = addons ?? [];
  }
}