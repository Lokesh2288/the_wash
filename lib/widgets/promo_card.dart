import 'package:clipboard/clipboard.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/promo_code.dart';
import '../utils/promo_utils.dart';

class PromoCard extends StatelessWidget {
  final PromoCode promo;
  final bool selectionMode;
  final VoidCallback? onApply;

  const PromoCard({
    Key? key,
    required this.promo,
    this.selectionMode = false,
    this.onApply,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final expiry = promo.expiryDate.toDate();
    final now = DateTime.now();
    final isExpired = expiry.isBefore(now);
    final isPercentage = promo.discountType == "percentage";

    const primaryAccent = Color(0xFFFF8A00);
    const textDark = Color(0xFF1F2937);
    const textMuted = Color(0xFF6B7280);

    // Format a punchy subtext string dynamically to hide dense icon grids
    final discountCapText = isPercentage ? " up to ₹${promo.maxDiscount
        .toInt()}" : "";
    final termsSummary = "Valid on orders above ₹${promo.minOrderValue
        .toInt()}$discountCapText • Valid till ${DateFormat('dd MMM').format(
        expiry)}";

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
        // Subtle modern boundary line
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.015),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Section: Core Offer Value & Action
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Brand Accent Icon/Badge (Swiggy/Zomato approach)
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: primaryAccent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.percent_rounded,
                        color: primaryAccent,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // 2. Clear Offer Title Hierarchy
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Row(
                          children: [

                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isExpired
                                    ? const Color(0xFFFEF2F2)
                                    : const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                promo.code,
                                style: TextStyle(
                                  color: isExpired
                                      ? const Color(0xFFDC2626)
                                      : textDark,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),

                            if (promo.firstBookingOnly) ...[
                              const SizedBox(width: 6),

                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  "FIRST BOOKING ONLY",
                                  style: TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                            ],

                            if (isExpired) ...[
                              const SizedBox(width: 6),

                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDC2626),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  "EXPIRED",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),

                        const SizedBox(height: 8),

                        Text(
                          promo.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                            fontSize: 12,
                            color: textDark,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // 3. Dynamic Modern Call-to-Action (CTA)
                  if (selectionMode)
                    TextButton(
                      onPressed: isExpired ? null : onApply,
                      style: TextButton.styleFrom(
                        foregroundColor: primaryAccent,
                        backgroundColor: primaryAccent.withOpacity(0.08),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        "APPLY",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      onPressed: isExpired
                          ? null
                          : () {
                        FlutterClipboard.copy(promo.code);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: textDark,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            content: Text('Code "${promo.code}" copied!'),
                          ),
                        );
                      },
                      icon: const Icon(
                          Icons.copy_rounded, size: 20, color: textMuted),
                      tooltip: 'Copy Code',
                    ),
                ],
              ),
            ),

            // 4. Subtle Coupon-Style Separator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: List.generate(
                  40,
                      (index) =>
                      Expanded(
                        child: Container(
                          color: index % 2 == 0
                              ? Colors.transparent
                              : const Color(0xFFE5E7EB),
                          height: 1,
                        ),
                      ),
                ),
              ),
            ),

            // 5. Clean, One-Line Context Footer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isExpired
                          ? "Expired on ${DateFormat("dd MMM yyyy").format(
                          expiry)}"
                          : termsSummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}