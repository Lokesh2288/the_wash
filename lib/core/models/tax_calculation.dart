class TaxCalculation {
  final double taxableAmount;
  final double gstAmount;
  final double cgstAmount;
  final double sgstAmount;
  final double igstAmount;
  final double totalAmount;
  final double gstPercent;
  final bool taxEnabled;
  final bool pricesIncludeTax;

  const TaxCalculation({
    required this.taxableAmount,
    required this.gstAmount,
    required this.cgstAmount,
    required this.sgstAmount,
    required this.igstAmount,
    required this.totalAmount,
    required this.gstPercent,
    required this.taxEnabled,
    required this.pricesIncludeTax,
  });

  Map<String, dynamic> toMap() => {
    'taxableAmount': taxableAmount,
    'gst': gstAmount,
    'cgst': cgstAmount,
    'sgst': sgstAmount,
    'igst': igstAmount,
    'gstPercentage': gstPercent,
    'taxEnabled': taxEnabled,
    'pricesIncludeTax': pricesIncludeTax,
    'finalAmount': totalAmount,
  };
}

class TaxCalculator {
  static TaxCalculation calculate({
    required double amount,
    required Map<String, dynamic> settings,
    bool interstate = false,
  }) {
    final enabled = settings['taxEnabled'] is bool
        ? settings['taxEnabled'] as bool : true;
    final includeTax = settings['pricesIncludeTax'] is bool
        ? settings['pricesIncludeTax'] as bool : false;
    final rate = _number(settings['gstPercent'], 18);
    final cgstRate = _number(settings['cgstPercent'], rate / 2);
    final sgstRate = _number(settings['sgstPercent'], rate / 2);
    final igstRate = _number(settings['igstPercent'], rate);

    if (!enabled || amount <= 0) {
      return TaxCalculation(taxableAmount: amount, gstAmount: 0,
        cgstAmount: 0, sgstAmount: 0, igstAmount: 0,
        totalAmount: amount, gstPercent: 0, taxEnabled: enabled,
        pricesIncludeTax: includeTax);
    }

    final effectiveRate = interstate ? igstRate : cgstRate + sgstRate;
    final taxable = includeTax ? amount / (1 + effectiveRate / 100) : amount;
    final gst = includeTax ? amount - taxable : taxable * effectiveRate / 100;
    final igst = interstate ? gst : 0.0;
    final cgst = interstate ? 0.0 : gst * (effectiveRate == 0 ? 0 : cgstRate / effectiveRate);
    final sgst = interstate ? 0.0 : gst - cgst;
    final total = includeTax ? amount : taxable + gst;

    return TaxCalculation(
      taxableAmount: taxable, gstAmount: gst, cgstAmount: cgst,
      sgstAmount: sgst, igstAmount: igst, totalAmount: total,
      gstPercent: effectiveRate, taxEnabled: enabled,
      pricesIncludeTax: includeTax,
    );
  }

  static double _number(dynamic value, double fallback) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
