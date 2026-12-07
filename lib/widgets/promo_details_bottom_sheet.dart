import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// The same offer-details sheet can be opened from a booking or the promo list.
enum PromoDetailsMode { booking, catalogue }

Future<void> showPromoDetailsBottomSheet({
  required BuildContext context,
  required Map<String, dynamic> promo,
  required PromoDetailsMode mode,
  bool isApplied = false,
  bool isExpired = false,
  Future<
      void> Function(BuildContext sheetContext, bool remove)? onBookingAction,
}) async {
  HapticFeedback.lightImpact();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (sheetContext) =>
        _PromoDetailsSheet(
          promo: promo,
          mode: mode,
          isApplied: isApplied,
          isExpired: isExpired,
          onBookingAction: onBookingAction,
        ),
  );
}

class _PromoDetailsSheet extends StatefulWidget {
  const _PromoDetailsSheet({
    required this.promo,
    required this.mode,
    required this.isApplied,
    required this.isExpired,
    this.onBookingAction,
  });

  final Map<String, dynamic> promo;
  final PromoDetailsMode mode;
  final bool isApplied;
  final bool isExpired;
  final Future<void> Function(BuildContext sheetContext, bool remove)?
  onBookingAction;

  @override
  State<_PromoDetailsSheet> createState() => _PromoDetailsSheetState();
}

class _PromoDetailsSheetState extends State<_PromoDetailsSheet> {
  static const Color _orange = Color(0xFFFF6B00);
  static const Color _surfaceLight = Color(0xFFF8F9FA);
  static const Color _borderLight = Color(0xFFE5E7EB);
  static const Color _ink = Color(0xFF1F242D);
  static const Color _body = Color(0xFF374151);
  static const Color _muted = Color(0xFF6B7280);

  bool _copied = false;
  bool _busy = false;

  String _text(String key, [String fallback = '']) =>
      (widget.promo[key] ?? fallback).toString().trim();

  double _number(String key) {
    final value = widget.promo[key];
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  DateTime? _date(dynamic value) {
    if (value is DateTime) return value;
    if (value != null && value.runtimeType.toString() == 'Timestamp') {
      try {
        return (value as dynamic).toDate() as DateTime;
      } catch (_) {}
    }
    return null;
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _text('code')));
    if (mounted) setState(() => _copied = true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Promo code copied'),
        ),
      );
    }
  }

  Future<void> _bookingAction(bool remove) async {
    if (_busy || widget.onBookingAction == null) return;
    setState(() => _busy = true);
    try {
      await widget.onBookingAction!(context, remove);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _text('code');
    final title = _text('title', 'Special Offer');
    final description = _text(
      'shortDescription',
      _text('description', 'Save on your service booking.'),
    );
    final discountType = _text('discountType', 'percentage');
    final discount = _number('discountValue');
    final discountText = discountType == 'percentage'
        ? '${discount.toStringAsFixed(0)}% OFF'
        : '₹${discount.toStringAsFixed(0)} OFF';
    final expiry = _date(widget.promo['expiryDate']);
    final bottomInset = MediaQuery
        .of(context)
        .viewInsets
        .bottom;
    final terms = widget.promo['termsAndConditions'];
    final applicableServices = widget.promo['applicableServices'];

    final detailItems = <String>[
      'Get $discountText with code $code.',
      if (_number('maxDiscount') > 0)
        'Maximum discount: ₹${_number('maxDiscount').toStringAsFixed(0)}.',
      if (_number('minOrderValue') > 0)
        'Minimum booking value: ₹${_number('minOrderValue').toStringAsFixed(
            0)}.',
      if (description.isNotEmpty) description,
      if (widget.promo['firstBookingOnly'] == true)
        'Valid for first booking only.',
      if (widget.promo['perUserLimit'] != null && _number('perUserLimit') > 0)
        'Limited to ${_text('perUserLimit')} use(s) per user.',
      if (widget.promo['usageLimit'] != null && _number('usageLimit') > 0)
        'Limited to ${_text('usageLimit')} total redemptions.',
      if (applicableServices is List && applicableServices.isNotEmpty)
        'Applicable services: ${applicableServices.join(', ')}.',
      if (expiry != null)
        'Valid till ${DateFormat('dd MMM yyyy').format(expiry)}.',
    ];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery
            .of(context)
            .size
            .height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildTopHeader(
            context: context,
            code: code,
            title: title,
            description: description,
            discountText: discountText,
          ),
          const Divider(height: 1, thickness: 1, color: _borderLight),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Offer Details',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...detailItems.map(_bullet),
                  if (terms is List && terms.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Terms & Conditions',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...terms
                        .where((e) =>
                    e != null && e
                        .toString()
                        .trim()
                        .isNotEmpty)
                        .map((e) => _bullet(e.toString().trim())),
                  ],
                  if (widget.isExpired) ...[
                    const SizedBox(height: 6),
                    _bullet('This offer has expired.'),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              bottomInset > 0 ? bottomInset + 12 : 16,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: _borderLight)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x09000000),
                  blurRadius: 14,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: _buildActionButton(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader({
    required BuildContext context,
    required String code,
    required String title,
    required String description,
    required String discountText,
  }) {
    final badgeText = _text('badgeText');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 14, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD1D5DB),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_offer_rounded,
                  color: _orange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            discountText,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _orange,
                            ),
                          ),
                        ),
                        if (badgeText.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _surfaceLight,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _borderLight),
                            ),
                            child: Text(
                              badgeText,
                              style: const TextStyle(
                                color: _body,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.25,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description.isEmpty
                          ? 'Save on your service booking.'
                          : description,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: _surfaceLight,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Close',
                  constraints:
                  const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: _muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (widget.mode == PromoDetailsMode.booking && widget.isApplied)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: Color(0xFF16A34A),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Code $code applied',
                      style: const TextStyle(
                        color: Color(0xFF15803D),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _surfaceLight,
                border: Border.all(color: _borderLight),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  if (widget.mode == PromoDetailsMode.catalogue)
                    TextButton.icon(
                      onPressed: _copied ? null : _copyCode,
                      icon: Icon(
                        _copied ? Icons.check_rounded : Icons.copy_rounded,
                        size: 15,
                      ),
                      label: Text(
                        _copied ? 'Copied' : 'Copy',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: _orange,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  if (widget.mode == PromoDetailsMode.booking)
                    IconButton(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              behavior: SnackBarBehavior.floating,
                              content: Text('Coupon code copied'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(
                        Icons.content_copy_rounded,
                        size: 17,
                        color: _orange,
                      ),
                      constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _bullet(String text) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Icon(Icons.circle, size: 5.5, color: _orange),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  height: 1.45,
                  color: _body,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildActionButton() {
    final booking = widget.mode == PromoDetailsMode.booking;
    final label = widget.isExpired
        ? 'Offer Expired'
        : booking
        ? (widget.isApplied ? 'Remove Offer' : 'Apply Offer')
        : (widget.isApplied
        ? 'Applied'
        : _copied
        ? 'Remove copied code'
        : 'Copy Promo Code');
    final disabled = widget.isExpired ||
        (booking && _busy) ||
        (!booking && widget.isApplied);

    return ElevatedButton(
      onPressed: disabled
          ? null
          : () async {
        HapticFeedback.selectionClick();
        if (booking) {
          await _bookingAction(widget.isApplied);
        } else if (_copied) {
          final data = await Clipboard.getData('text/plain');
          if (data?.text == _text('code')) {
            await Clipboard.setData(const ClipboardData(text: ''));
          }
          if (mounted) setState(() => _copied = false);
        } else {
          await _copyCode();
        }
      },
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor:
        booking && widget.isApplied ? const Color(0xFF16A34A) : _orange,
        disabledBackgroundColor:
        widget.isApplied ? const Color(0xFFECFDF5) : const Color(0xFFE5E7EB),
        foregroundColor: Colors.white,
        disabledForegroundColor:
        widget.isApplied ? const Color(0xFF16A34A) : const Color(0xFF9CA3AF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      child: _busy
          ? const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      )
          : Text(
        label,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}