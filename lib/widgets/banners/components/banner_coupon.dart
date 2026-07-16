import 'dart:ui';

import 'package:flutter/material.dart';

class BannerCoupon extends StatelessWidget {
  final String code;

  final String prefix;

  final Color textColor;

  final Color borderColor;

  final Color backgroundColor;

  const BannerCoupon({
    super.key,
    required this.code,
    this.prefix = "USE CODE",
    this.textColor = Colors.white,
    this.borderColor = Colors.white24,
    this.backgroundColor = const Color.fromARGB(40, 255, 255, 255),
  });

  @override
  Widget build(BuildContext context) {
    if (code
        .trim()
        .isEmpty) {
      return const SizedBox();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 6,
          sigmaY: 6,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_offer_rounded,
                size: 16,
                color: Colors.white,
              ),

              const SizedBox(width: 6),

              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: "$prefix : ",
                      style: TextStyle(
                        color: textColor.withOpacity(.85),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TextSpan(
                      text: code.toUpperCase(),
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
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