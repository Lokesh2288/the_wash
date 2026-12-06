import 'package:flutter/material.dart';

class ModernNudeCard extends StatelessWidget {
  final String title;
  final String description;
  final String tag;
  final bool isTagActive;
  final Widget? extraContent;
  final VoidCallback? onTap;

  const ModernNudeCard({
    super.key,
    required this.title,
    required this.description,
    this.tag = 'Featured',
    this.isTagActive = true,
    this.extraContent,
    this.onTap,
  });

  // Theme Colors
  static const Color clearSurface = Color(0xFFFFFFFF);
  static const Color borderStroke = Color(0xFFEBE3DB);
  static const Color textPrimary = Color(0xFF333333);
  static const Color textSecondary = Color(0xFF7A7571);
  static const Color accentPeach = Color(0xFFFFE6D5);
  static const Color accentWarmCoral = Color(0xFFFF8343);
  static const Color nudeGreen = Color(0xFFE8F5E9);
  static const Color darkGreen = Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Main Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: clearSurface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Leave space for floating badge
                  if (tag.isNotEmpty)
                    const SizedBox(height: 10),

                  Text(
                    title,
                    style: const TextStyle(
                      color: textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    description,
                    style: const TextStyle(
                      color: textSecondary,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),

                  if (extraContent != null) ...[
                    const SizedBox(height: 16),
                    extraContent!,
                  ],
                ],
              ),
            ),

            // Floating Tag
            if (tag.isNotEmpty)
              Positioned(
                top: -10,
                right: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isTagActive
                        ? nudeGreen
                        : accentPeach,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      color: isTagActive
                          ? darkGreen
                          : Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}