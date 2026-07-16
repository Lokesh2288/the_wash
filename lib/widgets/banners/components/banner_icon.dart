import 'package:flutter/material.dart';

import '../../banner_utils.dart';

class BannerIcon extends StatelessWidget {
  final Map<String, dynamic> banner;

  final double size;

  final Color iconColor;

  final bool showBackground;

  const BannerIcon({
    super.key,
    required this.banner,
    this.size = 90,
    this.iconColor = Colors.white,
    this.showBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final imageType =
    (banner["image_type"] ?? "")
        .toString()
        .toLowerCase();

    final imageUrl =
    (banner["image_url"] ?? "")
        .toString();

    Widget child;

    /// -----------------------------
    /// Network Image
    /// -----------------------------
    if (imageType == "network" &&
        imageUrl.isNotEmpty) {
      child = Image.network(
        imageUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            _buildMaterialIcon(),
      );
    }

    /// -----------------------------
    /// Asset Image
    /// -----------------------------
    else if (imageType == "asset" &&
        imageUrl.isNotEmpty) {
      child = Image.asset(
        imageUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            _buildMaterialIcon(),
      );
    }

    /// -----------------------------
    /// Material Icon
    /// -----------------------------
    else {
      child = _buildMaterialIcon();
    }

    if (!showBackground) {
      return SizedBox(
        width: size,
        height: size,
        child: child,
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [

        Container(
          width: size + 20,
          height: size + 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(.08),
          ),
        ),

        SizedBox(
          width: size,
          height: size,
          child: child,
        ),
      ],
    );
  }

  Widget _buildMaterialIcon() {
    return Icon(
      BannerUtils.iconData(
        BannerUtils.icon(banner),
      ),
      color: iconColor,
      size: size * .75,
    );
  }
}