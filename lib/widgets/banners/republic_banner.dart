import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../banner_utils.dart';
import 'components/banner_button.dart';
import 'components/banner_coupon.dart';
import 'components/banner_icon.dart';
import 'abstract_background_painter.dart';
import 'decorations/decoration_builder.dart';

class RepublicBanner extends StatelessWidget {
  final Map<String, dynamic> banner;

  const RepublicBanner({super.key, required this.banner});

  @override
  Widget build(BuildContext context) {
    final title = BannerUtils.title(banner);
    final subtitle = BannerUtils.subtitle(banner);
    final offer = BannerUtils.offer(banner);
    final code = BannerUtils.code(banner);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFF9933),
            Colors.white,
            Color(0xFF138808),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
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
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      "🇮🇳 REPUBLIC DAY",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title.toUpperCase(),
                    style: GoogleFonts.montserrat(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    "$offer OFF",
                    style: GoogleFonts.bebasNeue(
                      fontSize: 52,
                      color: const Color(0xFF0B8043),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: Colors.black87),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      BannerButton(
                        text: BannerUtils.buttonText(banner),
                        backgroundColor: const Color(0xFFFF9933),
                        textColor: Colors.white,
                      ),
                      if (BannerUtils.hasCoupon(banner)) ...[
                        const SizedBox(width: 10),
                        Expanded(child: BannerCoupon(code: code)),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              right: -10,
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
                "*Terms & Conditions Apply",
                style: GoogleFonts.inter(
                  fontSize: 8,
                  color: Colors.black54,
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