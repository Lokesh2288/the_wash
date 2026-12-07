/// Single source of truth for customer-side booking price previews and
/// booking document totals. Amounts are in the configured currency unit.
class BookingPriceBreakdown {
  final double categorySubtotal;
  final double addonsSubtotal;
  final double subtotal;
  final double packageDiscount;
  final double subtotalAfterPackageDiscount;
  final double promoDiscount;
  final double payableBeforeTax;

  const BookingPriceBreakdown({
    required this.categorySubtotal,
    required this.addonsSubtotal,
    required this.subtotal,
    required this.packageDiscount,
    required this.subtotalAfterPackageDiscount,
    required this.promoDiscount,
    required this.payableBeforeTax,
  });

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  factory BookingPriceBreakdown.calculate({
    required Map<String, int> selectedCategories,
    required Map<String, double> categoryPrices,
    required Map<String, int> selectedAddons,
    required Map<String, dynamic> addonsData,
    Map<String, dynamic>? packageData,
    Map<String, dynamic>? appliedPromo,
  }) {
    var categoryTotal = 0.0;
    for (final entry in selectedCategories.entries) {
      categoryTotal += (categoryPrices[entry.key] ?? 0) * entry.value;
    }

    var addonsTotal = 0.0;
    for (final entry in selectedAddons.entries) {
      final addon = addonsData[entry.key];
      if (addon is Map) {
        addonsTotal += _number(addon['price']) * entry.value;
      }
    }

    final subtotal = categoryTotal + addonsTotal;
    final packagePercent = _number(packageData?['discountPercentage'])
        .clamp(0, 100).toDouble();
    final packageDiscount = subtotal * packagePercent / 100;
    final afterPackage =
        (subtotal - packageDiscount).clamp(0.0, double.infinity).toDouble();

    var promoDiscount = 0.0;
    if (appliedPromo != null) {
      final value = _number(appliedPromo['discountValue']);
      if (appliedPromo['discountType'] == 'percentage') {
        promoDiscount = afterPackage * value / 100;
        final maxDiscount = appliedPromo['maxDiscount'];
        if (maxDiscount != null) {
          promoDiscount =
              promoDiscount.clamp(0.0, _number(maxDiscount)).toDouble();
        }
      } else {
        promoDiscount = value;
      }
      // Discounts can never make the amount payable negative.
      promoDiscount = promoDiscount.clamp(0.0, afterPackage).toDouble();
    }

    return BookingPriceBreakdown(
      categorySubtotal: categoryTotal,
      addonsSubtotal: addonsTotal,
      subtotal: subtotal,
      packageDiscount: packageDiscount,
      subtotalAfterPackageDiscount: afterPackage,
      promoDiscount: promoDiscount,
      payableBeforeTax: (afterPackage - promoDiscount)
          .clamp(0.0, double.infinity)
          .toDouble(),
    );
  }
}
