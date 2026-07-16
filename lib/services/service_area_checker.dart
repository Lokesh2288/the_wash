import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class ServiceAreaChecker {

  static Future<bool> isLocationSupported() async {

    /// LOCATION ENABLED?
    bool serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      return false;
    }

    /// PERMISSION
    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission =
      await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }

    /// CURRENT LOCATION
    Position position =
    await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    /// GET CITY
    final placemarks =
    await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isEmpty) {
      return false;
    }

    final userCity =
    (placemarks.first.locality ?? "")
        .trim()
        .toLowerCase();

    /// FETCH SERVICES
    final snapshot =
    await FirebaseFirestore.instance
        .collection("services")
        .get();

    final Set<String> supportedCities = {};

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final areas =
      List<String>.from(
        data["serviceArea"] ?? [],
      );

      for (final area in areas) {
        supportedCities.add(
          area.toLowerCase().trim(),
        );
      }
    }

    return supportedCities.contains(userCity);
  }
}