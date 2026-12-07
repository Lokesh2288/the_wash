import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/promo_code.dart';

class PromoCard extends StatelessWidget {
  const PromoCard({
    super.key,
    required this.promo,
    this.selectionMode = false,
    this.isApplied = false,
    this.onApply,
    this.onTap,
    this.notchColor = const Color(0xFFF9FAFB),
  });

  final PromoCode promo;
  final bool selectionMode;
  final bool isApplied;
  final VoidCallback? onApply;
  final VoidCallback? onTap;
  final Color notchColor;

  static const Color orange = Color(0xFFFF5500);
  static const Color accentGreen = Color(0xFF16A34A);
  static const Color ink = Color(0xFF111827);
  static const Color mutedInk = Color(0xFF4B5563);

  String _primaryCondition() {
    final parts = <String>[];
    if (promo.minOrderValue > 0) {
      parts.add('Min ₹${promo.minOrderValue.toInt()}');
    }
    if (promo.discountType == 'percentage' && promo.maxDiscount > 0) {
      parts.add('Up to ₹${promo.maxDiscount.toInt()}');
    } else if (promo.discountType != 'percentage' && promo.discountValue > 0) {
      parts.add('Flat ₹${promo.discountValue.toInt()} off');
    } else if (promo.firstBookingOnly) {
      parts.add('First booking only');
    }
    if (parts.isEmpty) {
      return 'Eligible service bookings';
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final expired = promo.expiryDate.toDate().isBefore(DateTime.now());
    final condition = _primaryCondition();

    final Color badgeColor = expired
        ? const Color(0xFF6B7280)
        : accentGreen;

    final Color badgeFill = expired
        ? const Color(0xFFF9FAFB)
        : const Color(0xFFF0FDF4);

    final Color badgeBorder = expired
        ? const Color(0xFFD1D5DB)
        : const Color(0xFF86EFAC);

    final Color tagColor = expired
        ? const Color(0xFFE5E7EB)
        : const Color(0xFF34D399);

    final String actionLabel = expired
        ? 'Expired'
        : isApplied
        ? 'Applied'
        : selectionMode
        ? 'Apply'
        : 'Details';

    final Color actionColor = expired
        ? const Color(0xFF9CA3AF)
        : isApplied
        ? accentGreen
        : orange;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF111827).withValues(alpha: 0.045),
            blurRadius: 12,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: const Color(0xFF111827).withValues(alpha: 0.02),
            blurRadius: 3,
            spreadRadius: 0,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TOP SECTION
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            promo.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: expired ? const Color(0xFF6B7280) : ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            condition,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.3,
                              color: expired
                                  ? const Color(0xFF9CA3AF)
                                  : mutedInk,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View T&C',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: expired
                                      ? const Color(0xFF9CA3AF)
                                      : const Color(0xFF374151),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 15,
                                color: expired
                                    ? const Color(0xFF9CA3AF)
                                    : const Color(0xFF374151),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _CompactDiscountTag(
                      color: tagColor,
                      isExpired: expired,
                    ),
                  ],
                ),
              ),

              // HORIZONTAL DASHED DIVIDER
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 1,
                  child: CustomPaint(
                    painter: _HorizontalDashedPainter(
                      color: const Color(0xFFE5E7EB),
                    ),
                  ),
                ),
              ),

              // BOTTOM SECTION: Promo Code Pill + Action
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
                child: Row(
                  children: [
                    Flexible(
                      child: CustomPaint(
                        painter: _DashedRRectPainter(
                          color: badgeBorder,
                          radius: 6,
                          dashWidth: 4,
                          dashGap: 3,
                          strokeWidth: 1.1,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeFill,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            promo.code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: (expired || isApplied)
                          ? null
                          : (selectionMode ? onApply : onTap),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isApplied && !expired) ...[
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: accentGreen,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              actionLabel,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: actionColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactDiscountTag extends StatelessWidget {
  const _CompactDiscountTag({
    required this.color,
    required this.isExpired,
  });

  final Color color;
  final bool isExpired;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(2, 3),
            child: Transform.rotate(
              angle: -math.pi / 6,
              child: Container(
                width: 38,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isExpired ? 0.45 : 0.25),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    bottomLeft: Radius.circular(6),
                    topRight: Radius.circular(11),
                    bottomRight: Radius.circular(11),
                  ),
                ),
              ),
            ),
          ),
          Transform.rotate(
            angle: -math.pi / 5,
            child: Container(
              width: 39,
              height: 28,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  bottomLeft: Radius.circular(6),
                  topRight: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    isExpired
                        ? Icons.lock_outline_rounded
                        : Icons.percent_rounded,
                    size: 15,
                    color: isExpired ? const Color(0xFF9CA3AF) : Colors.white,
                  ),
                  Positioned(
                    right: 5,
                    child: Container(
                      width: 4.5,
                      height: 4.5,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizontalDashedPainter extends CustomPainter {
  const _HorizontalDashedPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0;

    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, 0),
        Offset((x + 3.5).clamp(0, size.width).toDouble(), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HorizontalDashedPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.radius,
    this.dashWidth = 4,
    this.dashGap = 3,
    this.strokeWidth = 1.1,
  });

  final Color color;
  final double radius;
  final double dashWidth;
  final double dashGap;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        (size.width - strokeWidth).clamp(0, double.infinity),
        (size.height - strokeWidth).clamp(0, double.infinity),
      ),
      Radius.circular(radius),
    );

    final path = Path()
      ..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashGap != dashGap ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}