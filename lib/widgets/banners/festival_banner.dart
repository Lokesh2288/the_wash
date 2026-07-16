import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../banner_utils.dart';
import 'components/banner_button.dart';
import 'components/banner_coupon.dart';
import 'components/banner_icon.dart';
import 'abstract_background_painter.dart';
import 'decorations/decoration_builder.dart';

class FestivalBanner extends StatelessWidget {
  final Map<String, dynamic> banner;

  const FestivalBanner({super.key, required this.banner});

  @override
  Widget build(BuildContext context) {
    final title = BannerUtils.title(banner);
    final subtitle = BannerUtils.subtitle(banner);
    final offer = BannerUtils.offer(banner);
    final code = BannerUtils.code(banner);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [
            BannerUtils.hexToColor(
              banner['start_color'],
              fallback: const Color(0xFFE65100),
            ),
            BannerUtils.hexToColor(
              banner['end_color'],
              fallback: const Color(0xFFFFC107),
            ),
          ],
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
            Positioned(
              top: 18,
              right: 20,
              child: Icon(
                Icons.auto_awesome,
                color: Colors.white.withOpacity(.7),
                size: 26,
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
                      color: Colors.white.withOpacity(.18),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      "🎉 FESTIVAL OFFER",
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
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    "$offer OFF",
                    style: GoogleFonts.bebasNeue(
                      color: Colors.white,
                      fontSize: 52,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: Colors.white),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      BannerButton(
                        text: BannerUtils.buttonText(banner),
                        backgroundColor: Colors.white,
                        textColor: Colors.black,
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
              right: -12,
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
                  color: Colors.white70,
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