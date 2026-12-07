import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../promo_details_bottom_sheet.dart';

/// Reusable promo carousel for screens that apply a promo locally.
/// The parent owns pricing and persistence; this widget only displays/selects.
class PromoCodeWidget extends StatefulWidget {
  const PromoCodeWidget({
    super.key,
    required this.serviceId,
    required this.appliedPromo,
    required this.onPromoApplied,
    required this.onPromoRemoved,
    this.bottomSpacing = 24,
    this.cardWidth,
  });

  final String serviceId;
  final Map<String, dynamic>? appliedPromo;
  final ValueChanged<Map<String, dynamic>> onPromoApplied;
  final VoidCallback onPromoRemoved;
  final double bottomSpacing;

  /// Optional width override. By default, matches the Booking Details card
  /// width (83% of the available screen width).
  final double? cardWidth;

  @override
  State<PromoCodeWidget> createState() => _PromoCodeWidgetState();
}

class _PromoCodeWidgetState extends State<PromoCodeWidget> {
  late Future<QuerySnapshot<Map<String, dynamic>>> _promosFuture;

  static const List<_PromoPalette> _palettes = [
    _PromoPalette(
      background: Color(0xFFF1ECFA),
      accent: Color(0xFF7556A8),
      text: Color(0xFF35264D),
    ),
    _PromoPalette(
      background: Color(0xFFEAF5EF),
      accent: Color(0xFF398565),
      text: Color(0xFF244B3A),
    ),
    _PromoPalette(
      background: Color(0xFFEAF2FB),
      accent: Color(0xFF4779B8),
      text: Color(0xFF263F5E),
    ),
    _PromoPalette(
      background: Color(0xFFF8F0E8),
      accent: Color(0xFFB47A43),
      text: Color(0xFF65462B),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadPromos();
  }

  @override
  void didUpdateWidget(covariant PromoCodeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serviceId != widget.serviceId) {
      _loadPromos();
    }
  }

  void _loadPromos() {
    _promosFuture = FirebaseFirestore.instance
        .collection('promoCodes')
        .where('isActive', isEqualTo: true)
        .get();
  }

  DateTime? _date(dynamic value) {
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    return null;
  }

  bool _isExpired(Map<String, dynamic> promo) {
    final expiry = _date(promo['expiryDate']);
    return expiry != null && expiry.isBefore(DateTime.now());
  }

  bool _isApplied(Map<String, dynamic> promo) {
    final current = (widget.appliedPromo?['code'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    final code = (promo['code'] ?? '').toString().trim().toUpperCase();

    return current.isNotEmpty && current == code;
  }

  String _discountText(Map<String, dynamic> promo) {
    final value = promo['discountValue'];
    final discount = value is num ? value : num.tryParse('$value') ?? 0;
    final type = (promo['discountType'] ?? 'percentage').toString();

    return type == 'percentage'
        ? '${discount.toStringAsFixed(0)}% OFF'
        : '₹${discount.toStringAsFixed(0)} OFF';
  }

  String _promoTitle(Map<String, dynamic> promo) {
    final title = (promo['title'] ?? '').toString().trim();
    return title.isNotEmpty ? title : 'Get ${_discountText(promo)}';
  }

  String _promoDescription(Map<String, dynamic> promo) {
    final shortDescription =
    (promo['shortDescription'] ?? '').toString().trim();
    if (shortDescription.isNotEmpty) return shortDescription;

    final description = (promo['description'] ?? '').toString().trim();
    if (description.isNotEmpty) return description;

    return '${_discountText(promo)} on your booking';
  }

  Future<void> _showDetails(Map<String, dynamic> promo, {
    required bool isApplied,
    required bool isExpired,
  }) async {
    await showPromoDetailsBottomSheet(
      context: context,
      promo: promo,
      // Booking mode provides Apply Offer / Remove Offer actions instead of
      // the catalogue's Copy Promo Code action. The parent still owns the
      // actual local promo and pricing state.
      mode: PromoDetailsMode.booking,
      isApplied: isApplied,
      isExpired: isExpired,
      onBookingAction: (sheetContext, remove) async {
        if (remove) {
          widget.onPromoRemoved();
        } else {
          widget.onPromoApplied(Map<String, dynamic>.from(promo));
        }

        if (sheetContext.mounted) {
          Navigator.of(sheetContext).pop();
        }

        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  remove
                      ? 'Promo code removed'
                      : '${(promo['code'] ??
                      'Promo code')} applied successfully',
                ),
              ),
            );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
      future: _promosFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 4);
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final promos = snapshot.data!.docs.where((doc) {
          final services = doc.data()['applicableServices'];
          return services is! List ||
              services.isEmpty ||
              services.contains(widget.serviceId);
        }).toList();

        if (promos.isEmpty) return const SizedBox.shrink();

        final screenWidth = MediaQuery
            .of(context)
            .size
            .width;
        final cardWidth = widget.cardWidth ?? screenWidth * 0.83;

        return Padding(
          padding: EdgeInsets.only(bottom: widget.bottomSpacing),
          child: SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: promos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final promo = promos[index].data();
                final applied = _isApplied(promo);
                final expired = _isExpired(promo);
                final palette = _palettes[index % _palettes.length];

                return _buildPromoCard(
                  promo: promo,
                  width: cardWidth,
                  palette: palette,
                  isApplied: applied,
                  isExpired: expired,
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildPromoCard({
    required Map<String, dynamic> promo,
    required double width,
    required _PromoPalette palette,
    required bool isApplied,
    required bool isExpired,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () =>
          _showDetails(
            promo,
            isApplied: isApplied,
            isExpired: isExpired,
          ),
      child: Container(
        width: width,
        height: 64,
        padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: palette.accent.withOpacity(0.16),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: palette.accent.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.percent_rounded,
                size: 19,
                color: palette.accent,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _promoTitle(promo),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                    ),
                  ),
                  Text(
                    _promoDescription(promo),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.15,
                      fontWeight: FontWeight.w500,
                      color: palette.accent.withOpacity(0.78),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Container(
              width: 1,
              height: 48,
              color: palette.accent.withOpacity(0.22),
            ),
            SizedBox(
              width: 62,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isApplied
                        ? Icons.check_circle_outline_rounded
                        : isExpired
                        ? Icons.timer_off_outlined
                        : Icons.arrow_forward_rounded,
                    size: 19,
                    color: palette.accent,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isApplied
                        ? 'Applied!'
                        : isExpired
                        ? 'Expired'
                        : 'View',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoPalette {
  const _PromoPalette({
    required this.background,
    required this.accent,
    required this.text,
  });

  final Color background;
  final Color accent;
  final Color text;
}
