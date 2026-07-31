import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ServiceOtpBottomSheet extends StatefulWidget {
  final String otp;
  final String? providerName;

  const ServiceOtpBottomSheet({
    super.key,
    required this.otp,
    this.providerName,
  });

  static Future<void> show(BuildContext context, {
    required String otp,
    String? providerName,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          ServiceOtpBottomSheet(
            otp: otp,
            providerName: providerName,
          ),
    );
  }

  @override
  State<ServiceOtpBottomSheet> createState() => _ServiceOtpBottomSheetState();
}

class _ServiceOtpBottomSheetState extends State<ServiceOtpBottomSheet> {
  bool _isCopied = false;

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: widget.otp));
    setState(() {
      _isCopied = true;
    });

    // Reset copied state back to orange after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isCopied = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E3A8A); // Slate Blue
    const titleColor = Color(0xFF0F172A); // Charcoal
    const subtitleColor = Color(0xFF475569); // Muted body text
    const cardBgColor = Color(0xFFF8FAFC); // Clean light background
    const darkBgColor = Color(0xFF424242); // Requested dark gray for icon
    const copyOrangeColor = Color(0xFFFF8A00); // Requested orange
    const copiedGreenColor = Color(0xFF22C55E); // Green color after copy

    final digits = widget.otp.split('');

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 24,
            spreadRadius: 4,
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [

          /// BOTTOM SHEET HANDLE
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 24),

          /// HEADER ICON (Updated color: 0xFF424242)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: darkBgColor,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              size: 32,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),

          /// TITLE
          const Text(
            "Start Service PIN",
            style: TextStyle(
              color: titleColor,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),

          /// SUBTITLE / USER INSTRUCTION
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              widget.providerName != null
                  ? "Share this code with ${widget
                  .providerName} once they arrive to safely initiate the service."
                  : "Share this code with your service provider upon arrival to start your service session.",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: subtitleColor,
                fontSize: 14,
                height: 1.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: 24),

          /// MODERN DIGIT BOX DISPLAY
          InkWell(
            onTap: _copyToClipboard,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: cardBgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _isCopied
                      ? copiedGreenColor.withOpacity(0.5)
                      : Colors.grey.shade200,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: digits.map((digit) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        width: 46,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: primaryColor.withOpacity(0.2),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          digit,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: darkBgColor,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  /// INLINE COPY BUTTON / STATUS
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Row(
                      key: ValueKey<bool>(_isCopied),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isCopied ? Icons.check_circle : Icons.copy_rounded,
                          size: 16,
                          color: _isCopied ? copiedGreenColor : copyOrangeColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _isCopied
                              ? "PIN Copied to Clipboard!"
                              : "Tap to copy code",
                          style: TextStyle(
                            color: _isCopied
                                ? copiedGreenColor
                                : copyOrangeColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          /// SECURITY TIP / NOTICE BANNER
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFFD97706),
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Do not share this code over phone calls or before the partner reaches your location.",
                    style: TextStyle(
                      color: Color(0xFF92400E),
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}