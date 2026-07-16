import 'package:flutter/material.dart';

const Map<String, IconData> _icons = {
  "car": Icons.directions_car,
  "wash": Icons.local_car_wash,
  "gift": Icons.card_giftcard,
  "coupon": Icons.local_offer,
  "offer": Icons.discount,
  "star": Icons.star,
  "home": Icons.home,
  "bolt": Icons.bolt,
  "clean": Icons.cleaning_services,
};

class BannerUtils {
  BannerUtils._();

  static Color hexToColor(String? hex, {
    Color fallback = const Color(0xFFFF8A00),
  }) {
    if (hex == null || hex
        .trim()
        .isEmpty) {
      return fallback;
    }

    String value = hex.trim().replaceAll("#", "");

    if (value.length == 6) {
      value = "FF$value";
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

  /// ------------------------------------------
  /// CREATE GRADIENT
  /// ------------------------------------------
  static LinearGradient gradient({
    required String? startColor,
    required String? endColor,
  }) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        hexToColor(startColor),
        hexToColor(endColor),
      ],
    );
  }

  /// ------------------------------------------
  /// TEMPLATE
  /// ------------------------------------------
  static String template(Map<String, dynamic> banner) {
    final value =
        banner["template"] ??
            banner["bg_type"] ??
            "modern";

    return value.toString().toLowerCase();
  }

  /// ------------------------------------------
  /// OFFER
  /// ------------------------------------------
  static String offer(Map<String, dynamic> banner) {
    return (banner["offer"] ?? "").toString();
  }

  /// ------------------------------------------
  /// TITLE
  /// ------------------------------------------
  static String title(Map<String, dynamic> banner) {
    return (banner["title"] ?? "").toString();
  }

  /// ------------------------------------------
  /// SUBTITLE
  /// ------------------------------------------
  static String subtitle(Map<String, dynamic> banner) {
    return (banner["subtitle"] ?? "").toString();
  }

  /// ------------------------------------------
  /// COUPON CODE
  /// ------------------------------------------
  static String code(Map<String, dynamic> banner) {
    return (banner["code"] ?? "").toString();
  }

  /// ------------------------------------------
  /// BUTTON TEXT
  /// ------------------------------------------
  static String buttonText(Map<String, dynamic> banner) {
    return (banner["buttonText"] ??
        banner["button_text"] ??
        "BOOK NOW")
        .toString();
  }

  /// ------------------------------------------
  /// BADGE TEXT
  /// ------------------------------------------
  static String badgeText(Map<String, dynamic> banner) {
    return (banner["badgeText"] ??
        banner["badge_text"] ??
        "GET")
        .toString();
  }

  /// ------------------------------------------
  /// ICON NAME
  /// ------------------------------------------
  static String icon(Map<String, dynamic> banner) {
    return (banner["icon"] ?? "").toString().toLowerCase();
  }

  /// ------------------------------------------
  /// ICON MAPPER
  /// ------------------------------------------
  static IconData iconData(String? icon) {
    return _icons[(icon ?? "").toLowerCase()] ??
        Icons.local_offer_rounded;
  }

  /// ------------------------------------------
  /// ACTIVE
  /// ------------------------------------------
  static bool isActive(Map<String, dynamic> banner) {
    return banner["isActive"] == true;
  }

  /// ------------------------------------------
  /// HAS COUPON
  /// ------------------------------------------
  static bool hasCoupon(Map<String, dynamic> banner) {
    final code = banner["code"];

    return code != null &&
        code
            .toString()
            .trim()
            .isNotEmpty;
  }

  /// ------------------------------------------
  /// VALID DATE
  /// ------------------------------------------
  static bool isExpired(Map<String, dynamic> banner) {
    final end = banner["end_date"];

    if (end == null) {
      return false;
    }

    DateTime? date;

    try {
      date = end.toDate();
    } catch (_) {
      return false;
    }

    return date != null && DateTime.now().isAfter(date);
  }

  /// ------------------------------------------
  /// DISCOUNT LABEL
  /// Example:
  /// GET 20% OFF
  /// UP TO 50% OFF
  /// ------------------------------------------
  static String discountLabel(Map<String, dynamic> banner) {
    return "${badgeText(banner)} ${offer(banner)} OFF";
  }
}