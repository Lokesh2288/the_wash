import 'package:intl/intl.dart';

String serviceName(String id) {
  switch (id) {
    case "car_wash":
      return "Doorstep Car Wash";

    case "ac_cleaning":
      return "AC Cleaning";

    case "pick&drop_laundry":
      return "Pick & Drop Laundry";

    case "watertank_cleaning":
      return "Water Tank Cleaning";

    default:
      return id;
  }
}

String formatDate(DateTime date) {
  return DateFormat("dd MMM yyyy").format(date);
}

int remainingDays(DateTime expiry) {
  return expiry
      .difference(DateTime.now())
      .inDays;
}