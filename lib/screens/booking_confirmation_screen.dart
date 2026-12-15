import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/services/app_audio_service.dart';
import 'booking_details_page.dart';

class BookingConfirmationScreen extends StatefulWidget {
  final String bookingId;

  const BookingConfirmationScreen({
    super.key,
    required this.bookingId,
  });

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen>
    with TickerProviderStateMixin {
  static const Color brandOrange = Color(0xFFFF5500);
  static const Color brandOrangeSoft = Color(0xFFFFF4E6);
  static const Color successGreen = Color(0xFF07994B);
  static const Color successGreenSoft = Color(0xFFE6F7EE);
  static const Color surfaceBg = Color(0xFFF6F7F9);
  static const Color inkPrimary = Color(0xFF14171F);
  static const Color inkSecondary = Color(0xFF667085);
  static const Color hairline = Color(0xFFEAECF0);

  bool _successSoundPlayed = false;

  late AnimationController _checkController;
  late AnimationController _pulseController;
  late AnimationController _confettiController;
  late AnimationController _slideController;

  late Animation<double> _checkScale;
  late Animation<double> _pulseScale;
  late Animation<Offset> _cardSlide;
  late Animation<double> _cardFade;

  @override
  void initState() {
    super.initState();

    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )
      ..repeat(reverse: true);

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );

    _checkScale = CurvedAnimation(
      parent: _checkController,
      curve: Curves.elasticOut,
    );

    _pulseScale = Tween<double>(begin: 1.0, end: 1.14).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _slideController,
        curve: Curves.easeOutCubic,
      ),
    );

    _cardFade = CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOut,
    );

    _checkController.forward();
    _confettiController.forward();
    _slideController.forward();
  }

  void _playBookingSuccessSound() {
    if (_successSoundPlayed) return;

    _successSoundPlayed = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      AppAudioService.instance.playBookingSuccess();
    });
  }

  @override
  void dispose() {
    _checkController.dispose();
    _pulseController.dispose();
    _confettiController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _parseDate(value);
    if (date == null) return "-";
    return DateFormat("dd MMM yyyy").format(date);
  }

  String _formatAddress(dynamic address) {
    if (address is! Map) return "-";

    final parts = [
      address["houseNo"],
      address["area"],
      address["city"],
      address["state"],
      address["pincode"],
    ];

    return parts
        .where((e) =>
    e != null && e
        .toString()
        .trim()
        .isNotEmpty)
        .map((e) => e.toString().trim())
        .toSet()
        .join(", ");
  }

  String _formatAmount(dynamic amount) {
    final value = amount is num
        ? amount.toDouble()
        : double.tryParse(amount?.toString() ?? "") ?? 0;

    return NumberFormat.currency(
      locale: "en_IN",
      symbol: "₹",
      decimalDigits: 2,
    ).format(value);
  }

  void _copyBookingId(String id) {
    Clipboard.setData(ClipboardData(text: id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          "Booking ID copied to clipboard",
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: inkPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// 1. Modern Celebratory Hero Header (Zomato / Blinkit style)
  Widget _buildHeroHeader(String bookingNumber) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE3F7EC),
            Color(0xFFF3FBF7),
            surfaceBg,
          ],
          stops: [0.0, 0.72, 1.0],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _confettiController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _ConfettiPainter(
                    progress: _confettiController.value,
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Column(
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ScaleTransition(
                        scale: _pulseScale,
                        child: Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            color: successGreen.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      ScaleTransition(
                        scale: _checkScale,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF0DB25B),
                                successGreen,
                              ],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: successGreen.withOpacity(0.32),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 42,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  "Booking confirmed",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.4,
                    color: inkPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  "Your slot with The Wash is locked in. We’ll notify\nyou once your wash specialist is assigned.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: inkSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Booking information card: booking ID, service, package, schedule and location.
  Widget _buildBookingInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: hairline,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Icon(
            icon,
            color: inkSecondary,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: inkSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value.isEmpty ? "-" : value,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBookingInfoCard(Map<String, dynamic> data) {
    final String bookingNumber =
    (data["bookingId"] ?? widget.bookingId).toString();
    final String serviceName = (data["serviceName"] ?? "-").toString();
    final String packageName = (data["packageName"] ?? "-").toString();
    final String timeSlot = (data["timeSlot"] ?? "").toString();

    final DateTime? serviceDate = _parseDate(data["serviceDate"]);
    final String formattedDateTime = [
      if (serviceDate != null)
        DateFormat("EEE, dd MMM yyyy").format(serviceDate),
      if (timeSlot
          .trim()
          .isNotEmpty) timeSlot.trim(),
    ].join(" • ");

    final dynamic rawAddress = data["address"];
    final Map? addressMap = rawAddress is Map ? rawAddress : null;
    final String addressLabel =
    (addressMap?["label"] ?? "").toString().trim();
    final String formattedAddress = _formatAddress(rawAddress);
    final String locationText = [
      if (addressLabel.isNotEmpty) addressLabel,
      if (formattedAddress != "-") formattedAddress,
    ].join("\n");

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF101828).withOpacity(0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => _copyBookingId(bookingNumber),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      "#$bookingNumber",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                        color: inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: inkSecondary,
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: hairline),
          ),
          _buildBookingInfoRow(
            icon: Icons.cleaning_services_rounded,
            title: "Service",
            value: serviceName,
          ),
          const SizedBox(height: 16),
          _buildBookingInfoRow(
            icon: Icons.inventory_2_outlined,
            title: "Package",
            value: packageName,
          ),
          const SizedBox(height: 16),
          _buildBookingInfoRow(
            icon: Icons.calendar_month_rounded,
            title: "Service date & time",
            value: formattedDateTime.isEmpty ? "-" : formattedDateTime,
          ),
          const SizedBox(height: 16),
          _buildBookingInfoRow(
            icon: Icons.location_on_rounded,
            title: "Service location",
            value: locationText.isEmpty ? "-" : locationText,
          ),
        ],
      ),
    );
  }

  /// 5. Bill & Receipt Card
  Widget _buildBillReceiptCard(Map<String, dynamic> data) {
    final String bookingNumber =
    (data["bookingId"] ?? widget.bookingId).toString();
    final String bookingDate = _formatDate(data["bookingDate"]);
    final String paymentStatus =
    (data["paymentStatus"] ?? "Pending").toString().toUpperCase();
    final bool isPaid = paymentStatus == "PAID" || paymentStatus == "SUCCESS";
    final String totalAmount =
    _formatAmount(data["finalAmount"] ?? data["totalAmount"]);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hairline),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF101828).withOpacity(0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.receipt_long_rounded,
                      size: 18,
                      color: inkPrimary,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      "Bill & Booking Receipt",
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.2,
                        color: inkPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Booking ID",
                      style: TextStyle(
                        fontSize: 13,
                        color: inkSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    InkWell(
                      onTap: () => _copyBookingId(bookingNumber),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: brandOrangeSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              bookingNumber,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: brandOrange,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.copy_rounded,
                              size: 13,
                              color: brandOrange,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Booked On",
                      style: TextStyle(
                        fontSize: 13,
                        color: inkSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      bookingDate,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: inkPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            height: 20,
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: surfaceBg,
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(10),
                      bottomRight: Radius.circular(10),
                    ),
                  ),
                ),
                Expanded(
                  child: CustomPaint(
                    painter: _DashedLinePainter(color: const Color(0xFFD0D5DD)),
                  ),
                ),
                Container(
                  width: 10,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: surfaceBg,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(10),
                      bottomLeft: Radius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "Total Payable",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: inkPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Inclusive of all taxes",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: inkSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  totalAmount,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.3,
                    color: inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Sticky Bottom Action Bar (Exact same color theme & 30px pill button radius)
  Widget _buildSideBySideActions() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery
            .of(context)
            .padding
            .bottom + 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: hairline),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF101828).withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: _backToHome,
                style: OutlinedButton.styleFrom(
                  foregroundColor: inkPrimary,
                  backgroundColor: Colors.white,
                  side: const BorderSide(
                    color: Color(0xFFD0D5DD),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text(
                  "Back to Home",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _viewBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandOrange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Flexible(
                      child: Text(
                        "View Booking",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _viewBooking() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BookingDetailsPage(
              bookingId: widget.bookingId,
            ),
      ),
          (route) => route.isFirst,
    );
  }

  void _backToHome() {
    Navigator.of(context).popUntil(
          (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceBg,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection("bookings")
              .doc(widget.bookingId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: brandOrange,
                ),
              );
            }

            if (snapshot.hasError ||
                !snapshot.hasData ||
                !snapshot.data!.exists) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: hairline),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.error_outline_rounded,
                            color: Colors.red,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          "Unable to load booking details",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                            color: inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: _backToHome,
                          child: const Text(
                            "Back to Home",
                            style: TextStyle(
                              color: brandOrange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final data = snapshot.data?.data();

            if (data == null) {
              return const Center(
                child: Text("Unable to load booking details"),
              );
            }

            // Play only after booking details have loaded successfully.
            _playBookingSuccessSound();

            final String bookingNumber =
            (data["bookingId"] ?? widget.bookingId).toString();

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      children: [
                        _buildHeroHeader(bookingNumber),
                        SlideTransition(
                          position: _cardSlide,
                          child: FadeTransition(
                            opacity: _cardFade,
                            child: Padding(
                              padding:
                              const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                children: [
                                  _buildBookingInfoCard(data),
                                  const SizedBox(height: 12),
                                  _buildBillReceiptCard(data),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _buildSideBySideActions(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const double dashWidth = 5;
    const double dashSpace = 4;
    double startX = 4;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;

    while (startX < size.width - 4) {
      canvas.drawLine(
        Offset(startX, size.height / 2),
        Offset(startX + dashWidth, size.height / 2),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) => false;
}

class _ConfettiPainter extends CustomPainter {
  final double progress;

  _ConfettiPainter({required this.progress});

  static const List<Color> colors = [
    Color(0xFFFF5500),
    Color(0xFF07994B),
    Color(0xFF3B82F6),
    Color(0xFFE84D78),
    Color(0xFFFFC107),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final travel = Curves.easeOutCubic.transform(progress);

    for (int i = 0; i < 65; i++) {
      final angle = random.nextDouble() * math.pi * 2;
      final baseRadius = 42 + random.nextDouble() * 55;
      final burstDistance = 14 + random.nextDouble() * 42;
      final radius = baseRadius + burstDistance * travel;

      final x = size.width / 2 + math.cos(angle) * radius;
      final y =
          size.height * 0.44 + math.sin(angle) * radius + (travel * 12);

      final opacity = (1 - progress * 0.78).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = colors[i % colors.length].withOpacity(opacity);

      final rect = Rect.fromCenter(
        center: Offset(x, y),
        width: 3.5 + random.nextDouble() * 3,
        height: 3.5 + random.nextDouble() * 5,
      );

      canvas.save();
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(angle + progress * 2.4);
      canvas.translate(-rect.center.dx, -rect.center.dy);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect,
          const Radius.circular(2),
        ),
        paint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}