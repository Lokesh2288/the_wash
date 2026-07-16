import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ServiceOtpBottomSheet extends StatelessWidget {
  final String otp;

  const ServiceOtpBottomSheet({
    super.key,
    required this.otp,
  });

  static Future<void> show(BuildContext context, {
    required String otp,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          ServiceOtpBottomSheet(
            otp: otp,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Premium color palette
    const primaryColor = Color(0xFF1E3A8A); // Deep Slate Blue
    const iconBgColor = Color(0xFFF1F5F9); // Soft Slate Gray
    const otpBgColor = Color(0xFFF8FAFC); // Clean, modern light gray
    const titleColor = Color(
        0xFF0F172A); // Deep charcoal for premium typography
    const subtitleColor = Color(0xFF475569); // Muted body text

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(32), // Slightly more rounded for a modern look
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 20,
            spreadRadius: 2,
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          /// THE HANDLES (Pill indicator)
          Container(
            width: 38,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 32),

          /// SHIELD ICON
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape
                  .circle, // Circular shapes often feel more premium than rounded squares
            ),
            child: const Icon(
              Icons.shield_outlined,
              // Changed to shield for a secure, premium service vibe
              size: 28,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 16),

          /// TITLE
          const Text(
            "Service Verification",
            style: TextStyle(
              color: titleColor,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5, // Tighter tracking for premium display fonts
            ),
          ),
          const SizedBox(height: 8),

          /// SUBTITLE DESCRIPTION
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              "Share this OTP with your service agent to securely begin your session.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 14,
                height: 1.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: 28),

          /// PREMIUM OTP CONTAINER
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: otp));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('OTP copied to clipboard'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: Container(
              width: double.infinity,
              // padding: const EdgeInsets.symmetric(vertical: 22),
              child: Column(
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) {
                      return const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFA726),
                          Color(0xFFFF8A00),
                          Color(0xFFFF5E00),
                        ],
                      ).createShader(bounds);
                    },
                    child: Text(
                      otp.split('').join(' '),
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}