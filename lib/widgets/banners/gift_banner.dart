import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../banner_utils.dart';
import 'components/banner_button.dart';
import 'components/banner_coupon.dart';
import 'components/banner_icon.dart';
import 'abstract_background_painter.dart';
import 'decorations/decoration_builder.dart';

class GiftBanner extends StatelessWidget {
  final Map<String, dynamic> banner;

  const GiftBanner({super.key, required this.banner});

  @override
  Widget build(BuildContext context) {
    final title = BannerUtils.title(banner);
    final subtitle = BannerUtils.subtitle(banner);
    final offer = BannerUtils.offer(banner);
    final code = BannerUtils.code(banner);
    final buttonText = BannerUtils.buttonText(banner);

    final start = BannerUtils.hexToColor(banner['start_color'],
        fallback: const Color(0xFF7B1FA2));
    final end = BannerUtils.hexToColor(banner['end_color'],
        fallback: const Color(0xFFE91E63));

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecorationBuilder.build(
                banner["decoration"],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 130, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.15),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      '🎁 SPECIAL GIFT',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        offer,
                        style: GoogleFonts.bebasNeue(
                          color: Colors.yellowAccent,
                          fontSize: 48,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'OFF',
                        style: GoogleFonts.bebasNeue(
                          color: Colors.white,
                          fontSize: 40,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(.95),
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      BannerButton(
                        text: buttonText,
                        backgroundColor: Colors.white,
                        textColor: Colors.black,
                      ),
                      if(BannerUtils.hasCoupon(banner))...[
                        const SizedBox(width: 10),
                        Expanded(child: BannerCoupon(code: code)),
                      ]
                    ],
                  )
                ],
              ),
            ),
            Positioned(
              right: -15,
              bottom: -10,
              child: BannerIcon(
                banner: banner,
                size: 150,
                showBackground: false,
              ),
            ),
            Positioned(
              right: 12,
              bottom: 8,
              child: Text(
                '*Terms & Conditions Apply',
                style: GoogleFonts.inter(
                  color: Colors.white70,
                  fontSize: 8,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}