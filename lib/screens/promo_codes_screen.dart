import 'package:flutter/material.dart';

import '../models/promo_code.dart';
import '../services/promo_service.dart';
import '../widgets/promo_card.dart';
import '../widgets/promo_details_bottom_sheet.dart';

class PromoCodesScreen extends StatefulWidget {
  final bool selectionMode;

  /// The promo code currently applied to the booking, if any.
  final String? appliedPromoCode;

  const PromoCodesScreen({
    super.key,
    this.selectionMode = false,
    this.appliedPromoCode,
  });

  @override
  State<PromoCodesScreen> createState() => _PromoCodesScreenState();
}

class _PromoCodesScreenState extends State<PromoCodesScreen> {
  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _primaryOrangeBorder = Color(0xFFFFC7AD);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF4B5563);
  static const Color _hairline = Color(0xFFE5E7EB);
  static const Color _surfaceSubtle = Color(0xFFF8FAFC);
  static const int _pageStep = 10;

  final PromoService _promoService = PromoService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = "";
  String? _inlineError;
  int _visibleCount = _pageStep;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _visibleCount = _pageStep;
      _inlineError = null;
    });
    await Future.delayed(const Duration(milliseconds: 400));
  }

  bool _isExpired(PromoCode promo) {
    return promo.expiryDate.toDate().isBefore(DateTime.now());
  }

  bool _isApplied(PromoCode promo) {
    final applied = widget.appliedPromoCode?.trim().toUpperCase();
    if (applied == null || applied.isEmpty) return false;
    return applied == promo.code.trim().toUpperCase();
  }

  double _estimatedValue(PromoCode promo) {
    if (promo.discountType == 'percentage') {
      return promo.maxDiscount > 0 ? promo.maxDiscount : promo.discountValue;
    }
    return promo.discountValue;
  }

  void _submitManualCode(List<PromoCode> allPromos) {
    final raw = _searchController.text.trim();
    if (raw.isEmpty) {
      setState(() => _inlineError = 'Enter a promo code to check');
      return;
    }

    final match = allPromos.cast<PromoCode?>().firstWhere(
          (p) => p != null && p.code.trim().toUpperCase() == raw.toUpperCase(),
      orElse: () => null,
    );

    if (match == null) {
      setState(() => _inlineError = 'No matching promo code found');
      return;
    }

    if (_isExpired(match)) {
      setState(() => _inlineError = 'This promo code has expired');
      return;
    }

    setState(() => _inlineError = null);

    if (widget.selectionMode) {
      Navigator.pop(context, match);
    } else {
      _openDetails(match);
    }
  }

  Map<String, dynamic> _toPromoMap(PromoCode promo) {
    return <String, dynamic>{
      ...promo.rawData,
      'id': promo.id,
      'code': promo.code,
      'title': promo.title,
      'discountType': promo.discountType,
      'discountValue': promo.discountValue,
      'maxDiscount': promo.maxDiscount,
      'minOrderValue': promo.minOrderValue,
      'firstBookingOnly': promo.firstBookingOnly,
      'isActive': promo.isActive,
      'expiryDate': promo.expiryDate,
      'applicableServices': promo.applicableServices,
      'perUserLimit': promo.perUserLimit,
      'usageLimit': promo.usageLimit,
      'usedCount': promo.usedCount,
    };
  }

  void _openDetails(PromoCode promo) {
    showPromoDetailsBottomSheet(
      context: context,
      promo: _toPromoMap(promo),
      mode: PromoDetailsMode.catalogue,
      isApplied: _isApplied(promo),
      isExpired: _isExpired(promo),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surfaceSubtle,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.white,
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: _inkPrimary,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: _inkPrimary,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        title: const Text(
          "Offers & Promo Codes",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _inkPrimary,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: StreamBuilder<List<PromoCode>>(
        stream: _promoService.getPromoCodes(),
        builder: (context, snapshot) {
          final allPromos = snapshot.data ?? const <PromoCode>[];

          return Column(
            children: [
              _buildSearchAndApplyBar(allPromos),
              if (widget.appliedPromoCode != null &&
                  widget.appliedPromoCode!.trim().isNotEmpty)
                _buildAppliedBanner(widget.appliedPromoCode!.trim()),
              const Divider(
                height: 1,
                thickness: 1,
                color: _hairline,
              ),
              Expanded(
                child: _buildBodyList(snapshot),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchAndApplyBar(List<PromoCode> allPromos) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (value) =>
                      setState(() {
                        _searchQuery = value;
                        _inlineError = null;
                        _visibleCount = _pageStep;
                      }),
                  onSubmitted: (_) => _submitManualCode(allPromos),
                  style: const TextStyle(fontSize: 14, color: _inkPrimary),
                  decoration: InputDecoration(
                    hintText: "Enter or search promo code...",
                    hintStyle: const TextStyle(
                      color: _inkSecondary,
                      fontSize: 13.5,
                    ),
                    prefixIcon: const Icon(
                      Icons.local_offer_outlined,
                      color: _inkSecondary,
                      size: 19,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: _inkSecondary,
                        size: 18,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = "";
                          _inlineError = null;
                          _visibleCount = _pageStep;
                        });
                      },
                    )
                        : null,
                    filled: true,
                    fillColor: _surfaceSubtle,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _hairline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _primaryOrange),
                    ),
                  ),
                ),
              ),
              if (widget.selectionMode) ...[
                const SizedBox(width: 10),
                SizedBox(
                  height: 42,
                  child: TextButton(
                    onPressed: _searchQuery
                        .trim()
                        .isEmpty
                        ? null
                        : () => _submitManualCode(allPromos),
                    style: TextButton.styleFrom(
                      foregroundColor: _primaryOrange,
                      disabledForegroundColor: const Color(0xFF9CA3AF),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      "Apply",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_inlineError != null) ...[
            const SizedBox(height: 6),
            Text(
              _inlineError!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFFDC2626),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAppliedBanner(String code) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF0FDF4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 17,
            color: Color(0xFF16A34A),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "Applied promo code: $code",
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF15803D),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyList(AsyncSnapshot<List<PromoCode>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return _buildLoadingWidget();
    }

    if (snapshot.hasError) {
      return Center(
        child: Text(
          snapshot.error.toString(),
          style: const TextStyle(color: Colors.redAccent),
        ),
      );
    }

    if (!snapshot.hasData || snapshot.data!.isEmpty) {
      return _buildEmptyWidget();
    }

    List<PromoCode> promos = snapshot.data!;

    if (_searchQuery
        .trim()
        .isNotEmpty) {
      final normalizedQuery = _searchQuery.trim().toLowerCase();
      promos = promos.where((promo) {
        return promo.code.toLowerCase().contains(normalizedQuery) ||
            promo.title.toLowerCase().contains(normalizedQuery);
      }).toList();
    }

    final activePromos = promos.where((promo) => !_isExpired(promo)).toList()
      ..sort((a, b) => _estimatedValue(b).compareTo(_estimatedValue(a)));
    final expiredPromos = promos.where((promo) => _isExpired(promo)).toList();

    final orderedPromos = [...activePromos, ...expiredPromos];

    if (orderedPromos.isEmpty) {
      return _buildEmptyWidget();
    }

    final visiblePromos = orderedPromos.take(_visibleCount).toList();
    final bool hasMore = orderedPromos.length > _visibleCount;
    final bool isFiltering = _searchQuery
        .trim()
        .isNotEmpty;

    final items = <Widget>[];
    bool addedBestHeader = false;
    bool addedAvailableHeader = false;
    bool addedExpiredHeader = false;

    for (final promo in visiblePromos) {
      final expired = _isExpired(promo);
      final applied = _isApplied(promo);

      if (!isFiltering && activePromos.isNotEmpty) {
        if (!expired && !addedBestHeader && promo.id == activePromos.first.id) {
          items.add(_buildSectionHeader("Best coupon for you"));
          addedBestHeader = true;
        } else if (!expired && !addedAvailableHeader) {
          items.add(_buildSectionHeader("Available coupons"));
          addedAvailableHeader = true;
        } else if (expired && !addedExpiredHeader) {
          items.add(_buildSectionHeader("Expired offers"));
          addedExpiredHeader = true;
        }
      }

      items.add(
        PromoCard(
          promo: promo,
          selectionMode: widget.selectionMode,
          isApplied: applied,
          notchColor: _surfaceSubtle,
          onApply: (applied || expired)
              ? null
              : () => Navigator.pop(context, promo),
          onTap: () => _openDetails(promo),
        ),
      );
    }

    if (hasMore) {
      items.add(
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextButton(
              onPressed: () => setState(() => _visibleCount += _pageStep),
              style: TextButton.styleFrom(
                foregroundColor: _primaryOrange,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              child: const Text(
                "Load more",
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: _primaryOrange,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      color: _primaryOrange,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: items,
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: _inkPrimary,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return const Center(
      child: CircularProgressIndicator(
        color: _primaryOrange,
        strokeWidth: 2.5,
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _primaryOrangeSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: _primaryOrangeBorder),
                ),
                child: const Icon(
                  Icons.local_offer_outlined,
                  size: 36,
                  color: _primaryOrange,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "No Offers Available",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: _inkPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Check back later for exciting offers and discount vouchers.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _inkSecondary,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}