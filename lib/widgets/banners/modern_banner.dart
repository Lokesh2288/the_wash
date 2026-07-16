import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../banner_utils.dart';
import 'components/banner_button.dart';
import 'components/banner_coupon.dart';
import 'components/banner_icon.dart';
import 'abstract_background_painter.dart';
import 'decorations/decoration_builder.dart';

class ModernBanner extends StatelessWidget {
  final Map<String, dynamic> banner;

  const ModernBanner({
    super.key,
    required this.banner,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final title = BannerUtils.title(banner);
    final subtitle = BannerUtils.subtitle(banner);
    final offer = BannerUtils.offer(banner);
    final code = BannerUtils.code(banner);

    final badgeText = BannerUtils.badgeText(banner);
    final buttonText = BannerUtils.buttonText(banner);

    final startColor = BannerUtils.hexToColor(
      banner["start_color"],
      fallback: const Color(0xFF0F2027),
    );

    final endColor = BannerUtils.hexToColor(
      banner["end_color"],
      fallback: const Color(0xFF203A43),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            startColor,
            endColor,
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          clipBehavior: Clip.none,
          children: [

            /// Decorative background
            Positioned.fill(
              child: DecorationBuilder.build(
                banner["decoration"],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  /// LEFT CONTENT
                  Expanded(
                    flex: 7,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [

                        /// ============================
                        /// TITLE
                        /// ============================
                        Text(
                          title.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: GoogleFonts.montserrat(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            height: 1,
                          ),
                        ),

                        const SizedBox(height: 10),

                        /// ============================
                        /// OFFER
                        /// ============================
                        RichText(
                          text: TextSpan(
                            children: [

                              TextSpan(
                                text: "${badgeText.toUpperCase()}\n",
                                style: GoogleFonts.inter(
                                  color: Colors.white.withOpacity(.90),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1,
                                  height: 1.45,
                                ),
                              ),

                              TextSpan(
                                text: offer.toUpperCase(),
                                style: GoogleFonts.bebasNeue(
                                  color: Colors.white,
                                  fontSize: 52,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                  height: 1,
                                ),
                              ),

                              TextSpan(
                                text: " OFF",
                                style: GoogleFonts.bebasNeue(
                                  color: const Color(0xFFFFD54F),
                                  fontSize: 52,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                  height: .9,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 10),

                        /// ============================
                        /// SUBTITLE
                        /// ============================
                        SizedBox(
                          width: screenWidth - 210, // Leave room for hero image
                          child: Text(
                            subtitle,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(.92),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.45,
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        /// ============================
                        /// CTA + COUPON
                        /// ============================
                        Row(
                          children: [

                            BannerButton(
                              text: buttonText,
                              backgroundColor: Colors.white,
                              textColor: Colors.black,
                            ),

                            if (BannerUtils.hasCoupon(banner)) ...[
                              const SizedBox(width: 12),

                              Expanded(
                                child: BannerCoupon(
                                  code: code,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  /// RIGHT SIDE
                  // const SizedBox(width: 60),
                ],
              ),
            ),

            /// =====================================================
            /// HERO IMAGE (Overflow Right Bottom)
            /// =====================================================
            Positioned(
              right: -12,
              bottom: -10,
              child: SizedBox(
                width: 145,
                height: 155,
                child: BannerIcon(
                  banner: banner,
                  size: 140,
                  showBackground: false,
                ),
              ),
            ),

            Positioned(
              left: 16,
              right: 16,
              bottom: 6,
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    "*Terms & Conditions Apply",
                    style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
            ),

            /// =====================================================
            /// BOTTOM RIGHT SOFT GLOW
            /// =====================================================
            Positioned(
              right: 24,
              bottom: 24,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(.06),
                ),
              ),
            ),

            /// =====================================================
            /// TOP LEFT SMALL DECORATION
            /// =====================================================
            Positioned(
              left: -30,
              top: -30,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(.05),
                ),
              ),
            ),

            /// =====================================================
            /// BOTTOM LEFT DECORATION
            /// =====================================================
            Positioned(
              left: -25,
              bottom: -25,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(.04),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}