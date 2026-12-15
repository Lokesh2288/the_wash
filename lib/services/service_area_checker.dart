import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/foundation.dart';

class ServiceAreaChecker {
  static Set<String>? _cachedSupportedCities;
  static DateTime? _cacheExpiresAt;
  static Future<Set<String>>? _citiesRequest;
  static const Duration _cacheDuration = Duration(minutes: 15);
  static const String _persistedCitiesKey = 'service_area_supported_cities_v1';
  static const String _persistedExpiryKey = 'service_area_supported_cities_expiry_v1';

  /// Checks whether the supplied coordinates are in a supported city.
  ///
  /// This is used for:
  /// - Saved default addresses
  /// - Newly selected map locations
  /// - Current GPS locations
  static Future<bool> isCoordinatesSupported({
    required double latitude,
    required double longitude,
  }) async {
    return await isCoordinatesSupportedResult(
          latitude: latitude,
          longitude: longitude,
        ) ??
        false;
  }

  /// Nullable variant distinguishes a confirmed unsupported location (false)
  /// from a temporary geocoding/network failure (null).
  static Future<bool?> isCoordinatesSupportedResult({
    required double latitude,
    required double longitude,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      ).timeout(const Duration(seconds: 6));

      debugPrint(
        '[SERVICE AREA] Reverse geocoding completed '
        'in ${stopwatch.elapsedMilliseconds}ms',
      );
      if (placemarks.isEmpty) return null;

      final place = placemarks.first;
      final userCity = (place.locality ??
              place.subAdministrativeArea ??
              place.administrativeArea ??
              '')
          .trim()
          .toLowerCase();

      if (userCity.isEmpty) return null;
      return isCitySupportedResult(userCity);
    } catch (error) {
      debugPrint('Coordinate serviceability check error: $error');
      return null;
    }
  }

  /// Checks whether a city exists in the service areas configured
  /// in the existing services collection.
  static Future<bool> isCitySupported(String city) async {
    return await isCitySupportedResult(city) ?? false;
  }

  /// Returns null when the service-area lookup itself fails. This prevents a
  /// transient offline lookup from being treated as a confirmed unsupported city.
  static Future<bool?> isCitySupportedResult(String city) async {
    final stopwatch = Stopwatch()..start();
    try {
      final normalizedCity = city.trim().toLowerCase();
      if (normalizedCity.isEmpty) return false;

      final supportedCities = await _getSupportedCities();
      final supported = supportedCities.contains(normalizedCity);
      debugPrint(
        '[SERVICE AREA] City validation completed '
        'in ${stopwatch.elapsedMilliseconds}ms '
        '(supported: $supported)',
      );
      return supported;
    } catch (error) {
      debugPrint('City serviceability lookup failed: $error');
      return null;
    }
  }

  static Future<Set<String>> _getSupportedCities() async {
    final now = DateTime.now();
    final cached = _cachedSupportedCities;
    if (cached != null &&
        _cacheExpiresAt != null &&
        now.isBefore(_cacheExpiresAt!)) {
      return cached;
    }

    final pending = _citiesRequest;
    if (pending != null) return pending;

    final request = _loadPersistedCitiesOrFetch();
    _citiesRequest = request;
    try {
      return await request;
    } finally {
      if (identical(_citiesRequest, request)) {
        _citiesRequest = null;
      }
    }
  }

  static Future<Set<String>> _loadPersistedCitiesOrFetch() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final encodedCities = preferences.getString(_persistedCitiesKey);
      final expiryMillis = preferences.getInt(_persistedExpiryKey);
      final nowMillis = DateTime.now().millisecondsSinceEpoch;

      if (encodedCities != null &&
          expiryMillis != null &&
          expiryMillis > nowMillis) {
        final decoded = jsonDecode(encodedCities);
        if (decoded is List) {
          final cities = decoded
              .whereType<String>()
              .map((city) => city.trim().toLowerCase())
              .where((city) => city.isNotEmpty)
              .toSet();
          if (cities.isNotEmpty) {
            _cachedSupportedCities = cities;
            _cacheExpiresAt = DateTime.fromMillisecondsSinceEpoch(expiryMillis);
            debugPrint('[SERVICE AREA] Loaded ${cities.length} cities from local cache');
            return cities;
          }
        }
      }
    } catch (error) {
      debugPrint('[SERVICE AREA] Persisted city cache read failed: $error');
    }

    return _fetchSupportedCities();
  }

  static Future<Set<String>> _fetchSupportedCities() async {
    final stopwatch = Stopwatch()..start();
    final snapshot = await FirebaseFirestore.instance
        .collection('services')
        .get()
        .timeout(const Duration(seconds: 8));

    final cities = <String>{};
    for (final doc in snapshot.docs) {
      final rawAreas = doc.data()['serviceArea'];
      if (rawAreas is! List) continue;
      for (final area in rawAreas) {
        if (area is String && area.trim().isNotEmpty) {
          cities.add(area.trim().toLowerCase());
        }
      }
    }

    debugPrint(
      '[SERVICE AREA] Services collection read completed '
      'in ${stopwatch.elapsedMilliseconds}ms '
      '(${snapshot.docs.length} documents)',
    );

    _cachedSupportedCities = cities;
    _cacheExpiresAt = DateTime.now().add(_cacheDuration);

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_persistedCitiesKey, jsonEncode(cities.toList()));
      await preferences.setInt(
        _persistedExpiryKey,
        _cacheExpiresAt!.millisecondsSinceEpoch,
      );
    } catch (error) {
      debugPrint('[SERVICE AREA] Persisted city cache save failed: $error');
    }

    return cities;
  }

  /// Call after service-area configuration changes to avoid using stale data.
  static void clearCache() {
    _cachedSupportedCities = null;
    _cacheExpiresAt = null;
    SharedPreferences.getInstance().then((preferences) {
      preferences.remove(_persistedCitiesKey);
      preferences.remove(_persistedExpiryKey);
    }).catchError((error) {
      debugPrint('[SERVICE AREA] Failed to clear persisted city cache: $error');
    });
  }

  /// Checks whether the device's current GPS location is supported.
  ///
  /// Retained for compatibility with existing callers.
  static Future<bool> isLocationSupported() async {
    try {
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) return false;

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return false;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      return isCoordinatesSupported(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (error) {
      print('Current location serviceability check error: $error');
      return false;
    }
  }
}