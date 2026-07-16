import 'dart:ui';

import 'package:flutter/material.dart';

import '../banner_utils.dart';
import 'components/banner_button.dart';
import 'components/banner_coupon.dart';
import 'components/banner_icon.dart';
import 'abstract_background_painter.dart';
import 'decorations/decoration_builder.dart';

class PremiumBanner extends StatelessWidget {
  final Map<String, dynamic> banner;

  const PremiumBanner({
    super.key,
    required this.banner,
  });

  @override
  Widget build(BuildContext context) {
    final title = BannerUtils.title(banner);
    final subtitle = BannerUtils.subtitle(banner);
    final offer = BannerUtils.offer(banner);
    final code = BannerUtils.code(banner);

    final badgeText = BannerUtils.badgeText(banner);
    final buttonText = BannerUtils.buttonText(banner);

    final startColor = BannerUtils.hexToColor(
      banner["start_color"],
      fallback: const Color(0xff1B1B1B),
    );

    final endColor = BannerUtils.hexToColor(
      banner["end_color"],
      fallback: const Color(0xff000000),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            startColor,
            endColor,
          ],
        ),
      ),
      child: Stack(
        children: [

          /// Background Painter
          Positioned.fill(
            child: DecorationBuilder.build(
              banner["decoration"],
            ),
          ),

          /// Gold Overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.amber.withOpacity(.10),
                    Colors.transparent,
                    Colors.amber.withOpacity(.06),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 18,
            ),
            child: Row(
              children: [

                ///==========================
                /// LEFT CONTENT
                ///==========================
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    mainAxisAlignment:
                    MainAxisAlignment.center,
                    children: [

                      _premiumBadge(),

                      const SizedBox(height: 12),

                      if (title.isNotEmpty)
                        Text(
                          title.toUpperCase(),
                          maxLines: 1,
                          overflow:
                          TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                      const SizedBox(height: 8),

                      RichText(
                        text: TextSpan(
                          children: [

                            TextSpan(
                              text: "$badgeText ",
                              style: const TextStyle(
                                color: Color(0xffffd58b),
                                fontSize: 28,
                                fontWeight:
                                FontWeight.bold,
                              ),
                            ),

                            TextSpan(
                              text: offer,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight:
                                FontWeight.w900,
                              ),
                            ),

                            const TextSpan(
                              text: " OFF",
                              style: TextStyle(
                                color: Color(0xffffd58b),
                                fontSize: 28,
                                fontWeight:
                                FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow:
                        TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 18),

                      if (BannerUtils.hasCoupon(
                        banner,
                      ))
                        BannerCoupon(
                          code: code,
                          backgroundColor:
                          Colors.white12,
                          borderColor:
                          Colors.amberAccent
                              .withOpacity(.25),
                        ),

                      const SizedBox(height: 18),

                      BannerButton(
                        text: buttonText,
                        backgroundColor:
                        const Color(0xffffd58b),
                        textColor:
                        Colors.black87,
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                ///==========================
                /// RIGHT
                ///==========================
                Expanded(
                  flex: 4,
                  child: Center(
                    child: BannerIcon(
                      banner: banner,
                      size: 120,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _premiumBadge() {
    return ClipRRect(
      borderRadius:
      BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 8,
          sigmaY: 8,
        ),
        child: Container(
          padding:
          const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            borderRadius:
            BorderRadius.circular(30),
            color: Colors.white10,
            border: Border.all(
              color:
              Colors.amber.withOpacity(.4),
            ),
          ),
          child: const Row(
            mainAxisSize:
            MainAxisSize.min,
            children: [

              Icon(
                Icons.workspace_premium,
                color: Color(0xffffd58b),
                size: 16,
              ),

              SizedBox(width: 6),

              Text(
                "PREMIUM",
                style: TextStyle(
                  color: Color(0xffffd58b),
                  fontWeight:
                  FontWeight.bold,
                  letterSpacing: 1,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}