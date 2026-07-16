import 'package:flutter/material.dart';

import 'banners/banner_model.dart';
import 'banners/gift_banner.dart';
import 'banners/modern_banner.dart';
import 'banners/premium_banner.dart';
import 'banners/republic_banner.dart';
import 'banners/festival_banner.dart';

class DynamicBanner extends StatelessWidget {
  final Map<String, dynamic> banner;

  const DynamicBanner({
    super.key,
    required this.banner,
  });

  @override
  Widget build(BuildContext context) {
    final template =
    (banner["template"] ?? "modern")
        .toString()
        .toLowerCase();

    switch (template) {
      case "festival":
        return FestivalBanner(banner: banner);

      case "gift":
        return GiftBanner(banner: banner);

      case "republic":
        return RepublicBanner(banner: banner);

      case "premium":
        return PremiumBanner(banner: banner);

      case "modern":
      default:
        return ModernBanner(banner: banner);
    }
  }
}