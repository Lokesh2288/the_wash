import 'package:flutter/material.dart';

import 'banners/banner_card.dart';

class DynamicBanner extends StatelessWidget {
  final Map<String, dynamic> banner;
  final Map<String, dynamic> settings;
  final VoidCallback? onTap;

  const DynamicBanner({
    super.key,
    required this.banner,
    this.settings = const {},
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BannerCard(
      banner: banner,
      settings: settings,
      onTap: onTap,
    );
  }
}