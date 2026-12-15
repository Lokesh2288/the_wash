import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:number_to_words_english/number_to_words_english.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../core/services/app_settings_service.dart';

class InvoiceService {

  static Future<void> generateInvoice({
    required String bookingDocId,
  }) async {
    try {
      /// FETCH BOOKING
      final bookingDoc = await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingDocId)
          .get();

      if (!bookingDoc.exists) {
        throw Exception('Booking not found');
      }

      final booking = bookingDoc.data()!;

      /// FETCH COMPANY SETTINGS
      final companyDoc = await FirebaseFirestore.instance
          .collection('settings')
          .doc('company')
          .get();

      if (!companyDoc.exists) {
        throw Exception('Company settings not found');
      }

      final company = companyDoc.data()!;
      Map<String, dynamic> invoiceSettings = {};
      try {
        invoiceSettings = await AppSettingsService.instance.getInvoiceSettings();
      } catch (e) {
        print('Invoice settings unavailable; using company defaults: $e');
      }

      /// BOOKING VALUES
      final bookingId = booking['bookingId'] ?? '';
      final serviceName = booking['serviceName'] ?? '';
      final packageName = booking['packageName'] ?? '';
      final userName = booking['userName'] ?? 'Customer';
      final paymentStatus = booking['paymentStatus'] ?? 'pending';
      final paymentMethod = booking['paymentMethod'] ?? '';
      final paymentId = booking['paymentId']?.toString() ?? '';
      final paymentDate = booking['paidAt'] != null
          ? DateFormat('dd MMM yyyy, hh:mm a')
          .format((booking['paidAt'] as Timestamp).toDate())
          : '';
      final phone = booking['phone'] ?? '';
      final cgst = (booking['cgst'] ?? 0).toDouble();
      final sgst = (booking['sgst'] ?? 0).toDouble();
      final packageDiscount = (booking['packageDiscount'] ?? 0).toDouble();
      final promoDiscount = (booking['promoDiscount'] ?? 0).toDouble();
      final rewardDiscount = (booking['rewardDiscount'] ?? 0).toDouble();
      final promoCode = booking['promoCode'] ?? '';
      final packageDiscountPercentage = (booking['packageDiscountPercentage'] ??
          0).toDouble();
      final categories = booking['categories'] ?? [];
      final addons = booking['addons'] ?? [];

      /// ADDRESS
      final address = booking['address'] ?? {};
      final fullAddress =
          '${address['houseNo'] ?? ''}, ${address['area'] ?? ''}\n'
          '${address['city'] ?? ''}, ${address['state'] ??
          ''} - ${address['pincode'] ?? ''}';

      /// DATE
      final bookingDate = booking['bookingDate'] != null
          ? (booking['bookingDate'] as Timestamp).toDate()
          : DateTime.now();
      final formattedDate = DateFormat('dd MMM yyyy').format(bookingDate);

      /// COMPANY DETAILS
      final companyName = company['companyName'] ?? 'The Wash';
      final gstNumber = company['gstNumber'] ?? '';
      final companyPhone = company['phone'] ?? '';
      final companyEmail = company['email'] ?? '';
      final invoicePrefix = invoiceSettings['invoicePrefix'] ?? company['invoicePrefix'] ?? 'INV';
      final companyAddress = '${company['addressLine1'] ??
          ''}, ${company['city'] ?? ''}, ${company['state'] ??
          ''} - ${company['pincode'] ?? ''}';
      final invoiceNumber = '$invoicePrefix/${DateTime
          .now()
          .year}/$bookingId';
      final showGstBreakup = invoiceSettings['showGstBreakup'] is bool
          ? invoiceSettings['showGstBreakup'] as bool : true;
      final invoiceTerms = (invoiceSettings['terms'] ?? '').toString().trim();

      /// CREATE PDF
      final pdf = pw.Document();

      /// OPTIONAL LOGO
      pw.ImageProvider? logoImage;
      pw.MemoryImage? paidSeal;
      pw.MemoryImage? pendingSeal;
      pw.MemoryImage? failedSeal;
      pw.MemoryImage? refundedSeal;
      // Prefer the company logo managed from Admin; retain bundled fallback.
      try {
        final logoUrl = (company['logoUrl'] ?? '').toString().trim();
        if (logoUrl.isNotEmpty) {
          logoImage = await networkImage(logoUrl);
        }
      } catch (e) {
        print('Company logo URL load error: $e');
      }
      if (logoImage == null) {
        try {
          final logoBytes = await rootBundle.load('assets/images/logo.png');
          logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
        } catch (_) {}
      }

      paidSeal = pw.MemoryImage(
        (await rootBundle.load('assets/images/paid_seal.png'))
            .buffer
            .asUint8List(),
      );

      pendingSeal = pw.MemoryImage(
        (await rootBundle.load('assets/images/pending_seal.png'))
            .buffer
            .asUint8List(),
      );

      failedSeal = pw.MemoryImage(
        (await rootBundle.load('assets/images/failed_seal.png'))
            .buffer
            .asUint8List(),
      );

      refundedSeal = pw.MemoryImage(
        (await rootBundle.load('assets/images/refunded_seal.png'))
            .buffer
            .asUint8List(),
      );

      pw.ImageProvider? signatureImage;

      try {
        final signatureUrl = invoiceSettings['signatureUrl'] ?? company['signatureUrl'] ?? '';

        if (signatureUrl
            .toString()
            .isNotEmpty) {
          signatureImage = await networkImage(signatureUrl);
        }
      } catch (e) {
        print('Signature load error: $e');
      }

      pdf.addPage(
        pw.MultiPage(
          pageTheme: pw.PageTheme(
            margin: const pw.EdgeInsets.symmetric(horizontal: 32, vertical: 40),

            buildBackground: (context) {
              return pw.Stack(
                children: [

                  /// Logo Watermark
                  if (logoImage != null)
                    pw.Center(
                      child: pw.Transform.rotate(
                        angle: 0.65,
                        child: pw.Opacity(
                          opacity: 0.05,
                          child: pw.Image(
                            logoImage,
                            width: 360,
                            height: 360,
                          ),
                        ),
                      ),
                    ),

                  /// Text Watermark
                  // pw.Center(
                  //   child: pw.Transform.rotate(
                  //     angle: -0.65,
                  //     child: pw.Opacity(
                  //       opacity: 0.06,
                  //       child: pw.Text(
                  //         "THE WASH\nCLEANING SERVICES",
                  //         textAlign: pw.TextAlign.center,
                  //         style: pw.TextStyle(
                  //           fontSize: 70,
                  //           fontWeight: pw.FontWeight.normal,
                  //           color: PdfColors.blueGrey300,
                  //           lineSpacing: 8,
                  //         ),
                  //       ),
                  //     ),
                  //   ),
                  // ),
                ],
              );
            },
          ),
          build: (context) {
            final List<pw.TableRow> rows = [];

            // Modern Table Header
            rows.add(
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColors.blueGrey800,
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(0)),
                ),
                children: [
                  _tableCell('Sr.', isHeader: true, align: pw.TextAlign.center),
                  _tableCell('Description', isHeader: true),
                  _tableCell('Qty', isHeader: true, align: pw.TextAlign.center),
                  _tableCell('Rate', isHeader: true, align: pw.TextAlign.right),
                  _tableCell(
                      'Taxable', isHeader: true, align: pw.TextAlign.right),
                  _tableCell(
                      'Total', isHeader: true, align: pw.TextAlign.right),
                ],
              ),
            );

            int srNo = 1;
            double subtotal = 0;

            /// CATEGORY ROWS
            for (final category in categories) {
              final qty = (category['qty'] ?? 1).toDouble();
              final price = (category['price'] ?? 0).toDouble();
              final rowTotal = qty * price;
              subtotal += rowTotal;

              rows.add(
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(bottom: pw.BorderSide(
                        color: PdfColors.grey200, width: 0.5)),
                  ),
                  children: [
                    _tableCell(srNo.toString(), align: pw.TextAlign.center),
                    _tableCell('$serviceName\n${category['name'] ?? ''}'),
                    _tableCell(
                        qty.toInt().toString(), align: pw.TextAlign.center),
                    _tableCell('Rs. ${price.toStringAsFixed(2)}',
                        align: pw.TextAlign.right),
                    _tableCell('Rs. ${rowTotal.toStringAsFixed(2)}',
                        align: pw.TextAlign.right),
                    _tableCell('Rs. ${rowTotal.toStringAsFixed(2)}',
                        align: pw.TextAlign.right),
                  ],
                ),
              );
              srNo++;
            }

            /// ADDONS
            double addonTotal = 0;
            for (final addon in addons) {
              final addonPrice = (addon['price'] ?? 0).toDouble();
              addonTotal += addonPrice;

              rows.add(
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(bottom: pw.BorderSide(
                        color: PdfColors.grey200, width: 0.5)),
                  ),
                  children: [
                    _tableCell(srNo.toString(), align: pw.TextAlign.center),
                    _tableCell('${addon['name']} (Addon)'),
                    _tableCell('1', align: pw.TextAlign.center),
                    _tableCell('Rs. ${addonPrice.toStringAsFixed(2)}',
                        align: pw.TextAlign.right),
                    _tableCell('Rs. ${addonPrice.toStringAsFixed(2)}',
                        align: pw.TextAlign.right),
                    _tableCell('Rs. ${addonPrice.toStringAsFixed(2)}',
                        align: pw.TextAlign.right),
                  ],
                ),
              );
              srNo++;
            }

            final subtotalAmount = subtotal + addonTotal;
            final taxableAmount = subtotalAmount - packageDiscount -
                promoDiscount - rewardDiscount;
            final finalGrandTotal = taxableAmount + cgst + sgst;

            return [

              /// BRAND & INVOICE META HEADER
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (logoImage != null)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 8),
                          child: pw.Image(logoImage, width: 85, height: 85),
                        ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        companyName.toUpperCase(),
                        style: pw.TextStyle(fontSize: 14,
                            fontWeight: pw.FontWeight.normal,
                            color: PdfColors.blueGrey800),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text('GSTIN: $gstNumber', style: const pw.TextStyle(
                          fontSize: 10, color: PdfColors.grey700)),
                      pw.SizedBox(height: 2),
                      pw.Container(
                        constraints: const pw.BoxConstraints(maxWidth: 200),
                        child: pw.Text(companyAddress,
                            style: const pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700)),
                      ),
                      pw.Text('Phone: $companyPhone',
                          style: const pw.TextStyle(
                              fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('Email: $companyEmail',
                          style: const pw.TextStyle(
                              fontSize: 10, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'TAX INVOICE',
                        style: pw.TextStyle(fontSize: 18,
                            fontWeight: pw.FontWeight.normal,
                            color: PdfColors.grey700),
                      ),
                      pw.SizedBox(height: 12),
                      _metaText('Invoice No:', invoiceNumber),
                      _metaText('Date:', formattedDate),
                      _metaText('Booking ID:', bookingId),
                      _metaText('Package:', '$serviceName ($packageName)'),
                    ],
                  ),
                ],
              ),

              pw.SizedBox(height: 30),

              /// CUSTOMER BILL TO SECTION
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: const pw.BoxDecoration(
                  color: PdfColors.grey50,
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('BILL TO', style: pw.TextStyle(fontSize: 10,
                            fontWeight: pw.FontWeight.normal,
                            color: PdfColors.grey700)),
                        pw.SizedBox(height: 4),
                        pw.Text(userName, style: pw.TextStyle(
                            fontSize: 12, fontWeight: pw.FontWeight.normal)),
                        pw.SizedBox(height: 2),
                        pw.Text('Phone: $phone',
                            style: const pw.TextStyle(fontSize: 10)),
                      ],
                    ),
                    pw.SizedBox(width: 20),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text('SERVICE ADDRESS', style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.normal,
                              color: PdfColors.grey700)),
                          pw.SizedBox(height: 4),
                          pw.Text(fullAddress, textAlign: pw.TextAlign.right,
                              style: const pw.TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 25),

              /// PRODUCT/SERVICES TABLE
              pw.Table(
                columnWidths: {
                  0: const pw.FlexColumnWidth(0.6),
                  1: const pw.FlexColumnWidth(4.4),
                  2: const pw.FlexColumnWidth(1),
                  3: const pw.FlexColumnWidth(2),
                  4: const pw.FlexColumnWidth(2),
                  5: const pw.FlexColumnWidth(2),
                },
                children: rows,
                border: pw.TableBorder.all(
                  color: PdfColors.grey400,
                  width: 0.6,
                ),
              ),

              pw.SizedBox(height: 20),

              /// TOTALS BREAKDOWN
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  // Payment Status Badge on Left
                  pw.Expanded(
                    child: pw.Container(
                      height: 120,
                      alignment: pw.Alignment.center,
                      child: buildSeal(
                        paymentStatus,
                        paidSeal,
                        pendingSeal,
                        failedSeal,
                        refundedSeal,
                      ),
                    ),
                  ),
                  // Totals Column on Right
                  pw.Container(
                    width: 250,
                    child: pw.Column(
                      children: [
                        _totalRow('Subtotal', subtotalAmount),
                        if (packageDiscount > 0)
                          _totalRow(
                              'Package Discount (${packageDiscountPercentage
                                  .toStringAsFixed(0)}%)', -packageDiscount,
                              isDiscount: true),
                        if (promoDiscount > 0)
                          _totalRow('Promo Discount', -promoDiscount,
                              isDiscount: true),
                        if (rewardDiscount > 0)
                          _totalRow('Referral Discount', -rewardDiscount,
                              isDiscount: true),
                        _totalRow('Taxable Amount', taxableAmount),
                        if (showGstBreakup && cgst > 0)
                          _totalRow('CGST', cgst),
                        if (showGstBreakup && sgst > 0)
                          _totalRow('SGST', sgst),
                        if (showGstBreakup && (booking['igst'] ?? 0) > 0)
                          _totalRow('IGST', (booking['igst'] ?? 0).toDouble()),
                        if (!showGstBreakup && (cgst + sgst) > 0)
                          _totalRow('GST', cgst + sgst),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 4),
                          child: pw.Divider(
                              color: PdfColors.grey400, thickness: 1),
                        ),
                        _totalRow(
                            'Total Payable', finalGrandTotal, isBold: true),

                        pw.SizedBox(height: 12),

                        pw.Container(
                          width: double.infinity,
                          padding: const pw.EdgeInsets.all(10),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey50,
                            border: pw.Border.all(
                              color: PdfColors.grey300,
                              width: 0.5,
                            ),
                            borderRadius: const pw.BorderRadius.all(
                              pw.Radius.circular(4),
                            ),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [

                              pw.Text(
                                'PAYMENT DETAILS',
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.normal,
                                  color: PdfColors.blueGrey800,
                                ),
                              ),

                              pw.SizedBox(height: 8),

                              _paymentRow(
                                'Method',
                                paymentMethod.toUpperCase(),
                              ),

                              _paymentRow(
                                'Status',
                                paymentStatus.toUpperCase(),
                                valueColor: paymentStatus.toLowerCase() ==
                                    "paid"
                                    ? PdfColors.green700
                                    : PdfColors.orange700,
                              ),

                              if (paymentId.isNotEmpty)
                                _paymentRow(
                                  'Transaction ID',
                                  paymentId,
                                ),

                              if (paymentDate.isNotEmpty)
                                _paymentRow(
                                  'Paid On',
                                  paymentDate,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 35),

              /// Dashed Line
              pw.Container(
                width: double.infinity,
                child: pw.Divider(
                  borderStyle: pw.BorderStyle.dashed,
                  color: PdfColors.grey500,
                  thickness: 0.8,
                ),
              ),

              pw.SizedBox(height: 18),

              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [

                  /// THANK YOU
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [

                      pw.Text(
                        'Thank you for choosing ${companyName}.',
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.normal,
                          color: PdfColors.black,
                        ),
                      ),

                      if (invoiceTerms.isNotEmpty) ...[
                        pw.SizedBox(height: 8),
                        pw.Container(
                          constraints: const pw.BoxConstraints(maxWidth: 260),
                          child: pw.Text(invoiceTerms,
                            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                        ),
                      ],
                      pw.SizedBox(height: 5),

                      pw.Text(
                        'We look forward to serving you again!',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey800,
                        ),
                      ),
                    ],
                  ),

                  /// SIGNATURE
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [

                      if (signatureImage != null)
                        pw.Image(
                          signatureImage,
                          width: 90,
                          height: 42,
                          fit: pw.BoxFit.contain,
                        ),

                      pw.SizedBox(height: 2),

                      pw.Container(
                        width: 95,
                        child: pw.Divider(
                          color: PdfColors.black,
                          thickness: 0.8,
                        ),
                      ),

                      pw.SizedBox(height: 3),

                      pw.Text(
                        'Authorized Signature',
                        style: const pw.TextStyle(
                          fontSize: 8.5,
                          color: PdfColors.black,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ];
          },
        ),
      );

      /// OPEN PDF PREVIEW
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
      );
    } catch (e) {
      print('Invoice Error: $e');
    }
  }

  /// Helper for modern Info Rows
  static pw.Widget _metaText(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.RichText(
        text: pw.TextSpan(
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
          children: [
            pw.TextSpan(text: '$label ',
                style: pw.TextStyle(fontWeight: pw.FontWeight.normal,
                    color: PdfColors.blueGrey700)),
            pw.TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  /// Modernised Custom Cell Helper
  static pw.Widget _tableCell(String text,
      {bool isHeader = false, pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 9.5,
          fontWeight: isHeader ? pw.FontWeight.normal : pw.FontWeight.normal,
          color: isHeader ? PdfColors.white : PdfColors.grey900,
        ),
      ),
    );
  }

  /// Modernised Custom Total Row Helper
  static pw.Widget _totalRow(String title, double amount,
      {bool isBold = false, bool isDiscount = false}) {
    final displayAmount = 'Rs. ${amount.abs().toStringAsFixed(2)}';
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: isBold ? 12 : 10,
              fontWeight: isBold ? pw.FontWeight.normal : pw.FontWeight.normal,
              color: isBold ? PdfColors.blueGrey900 : PdfColors.grey700,
            ),
          ),
          pw.Text(
            isDiscount ? '- $displayAmount' : displayAmount,
            style: pw.TextStyle(
              fontSize: isBold ? 12 : 10,
              fontWeight: isBold ? pw.FontWeight.normal : pw.FontWeight.normal,
              color: isDiscount
                  ? PdfColors.green700
                  : (isBold ? PdfColors.blueGrey900 : PdfColors.grey900),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _paymentRow(String title,
      String value, {
        PdfColor valueColor = PdfColors.black,
      }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [

          pw.SizedBox(
            width: 80,
            child: pw.Text(
              title,
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey700,
              ),
            ),
          ),

          pw.Text(
            ": ",
            style: const pw.TextStyle(fontSize: 9),
          ),

          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.normal,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget buildSeal(String paymentStatus,
      pw.MemoryImage? paidSeal,
      pw.MemoryImage? pendingSeal,
      pw.MemoryImage? failedSeal,
      pw.MemoryImage? refundedSeal,) {
    pw.MemoryImage? image;

    switch (paymentStatus.toLowerCase()) {
      case "paid":
        image = paidSeal;
        break;

      case "pending":
        image = pendingSeal;
        break;

      case "failed":
        image = failedSeal;
        break;

      case "refunded":
        image = refundedSeal;
        break;
    }

    if (image == null) {
      return pw.SizedBox();
    }

    return pw.Center(
      child: pw.Image(
        image,
        width: 100,
        height: 100,
        fit: pw.BoxFit.contain,
      ),
    );
  }

  /// AMOUNT IN WORDS
  static String _amountInWords(double amount) {
    final int rupees = amount.floor();
    final int paise = ((amount - rupees) * 100).round();
    final rupeesText = NumberToWordsEnglish.convert(rupees);

    if (paise > 0) {
      final paiseText = NumberToWordsEnglish.convert(paise);
      return '$rupeesText Rupees and $paiseText Paise';
    }
    return '$rupeesText Rupees';
  }
}