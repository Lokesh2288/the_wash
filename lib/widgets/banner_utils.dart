import 'package:flutter/material.dart';

class BannerUtils {
  BannerUtils._();

  static Color hexToColor(String? hex, {
    Color fallback = const Color(0xFF2563EB),
  }) {
    if (hex == null || hex
        .trim()
        .isEmpty) {
      return fallback;
    }

    var value = hex.trim().replaceAll('#', '');

    if (value.length == 6) {
      value = 'FF$value';
    }

    if (value.length != 8) {
      return fallback;
    }

    try {
      return Color(int.parse(value, radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  static String template(Map<String, dynamic> b, {
    Map<String, dynamic> settings = const {},
  }) {
    final value = (b['template'] ?? b['bg_type'] ?? '')
        .toString()
        .trim();

    if (value.isNotEmpty) {
      return value.toLowerCase();
    }

    return (settings['defaultTemplate'] ?? 'modern')
        .toString()
        .toLowerCase();
  }

  static String title(Map<String, dynamic> b) =>
      (b['title'] ?? '').toString();

  static String subtitle(Map<String, dynamic> b) =>
      (b['subtitle'] ?? '').toString();

  static String offer(Map<String, dynamic> b) =>
      (b['offer'] ?? '').toString();

  static String code(Map<String, dynamic> b) =>
      (b['code'] ?? '').toString();

  static String badgeText(Map<String, dynamic> b) =>
      (b['badge_text'] ?? b['badgeText'] ?? '').toString();

  static String buttonText(Map<String, dynamic> b, {
    Map<String, dynamic> settings = const {},
  }) {
    final value = (b['button_text'] ?? b['buttonText'] ?? '')
        .toString()
        .trim();

    if (value.isNotEmpty) return value;

    return (settings['defaultButtonText'] ?? 'Book Now')
        .toString();
  }

  static bool hasCoupon(Map<String, dynamic> b) =>
      code(b)
          .trim()
          .isNotEmpty;

  static String icon(Map<String, dynamic> b) =>
      (b['icon'] ?? '').toString().toLowerCase();

  static IconData iconData(String icon) {
    return icon == 'home'
        ? Icons.home_work_rounded
        : icon == 'clean'
        ? Icons.cleaning_services_rounded
        : icon == 'car'
        ? Icons.directions_car_filled_rounded
        : icon == 'gift'
        ? Icons.redeem_rounded
        : icon == 'bolt'
        ? Icons.bolt_rounded
        : Icons.local_offer_rounded;
  }
}