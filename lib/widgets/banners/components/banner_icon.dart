import 'package:material_ui/material_ui.dart';
import 'package:firebase_storage/firebase_storage.dart';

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
    final imageType = (banner["image_type"] ?? "")
        .toString()
        .toLowerCase();

    final imageUrl = (banner["image_url"] ?? "")
        .toString()
        .trim();

    Widget child;

    if (imageUrl.isEmpty) {
      child = _buildMaterialIcon();
    } else if (imageType == "asset") {
      child = Image.asset(
        imageUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _buildMaterialIcon(),
      );
    } else if (
    imageType == "network" ||
        imageType == "url" ||
        imageUrl.startsWith("gs://")
    ) {
      child = _buildNetworkImage(imageUrl);
    } else {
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
            color: Colors.white.withValues(alpha: 0.08),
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

  Widget _buildNetworkImage(String imageUrl) {
    if (imageUrl.startsWith('gs://')) {
      return FutureBuilder<String>(
        future: FirebaseStorage.instance
            .refFromURL(imageUrl)
            .getDownloadURL(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.hasError) {
            return _buildMaterialIcon();
          }

          return Image.network(
            snapshot.data!,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                _buildMaterialIcon(),
          );
        },
      );
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          _buildMaterialIcon(),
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