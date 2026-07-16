import 'package:clipboard/clipboard.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/promo_code.dart';
import '../utils/promo_utils.dart';

class PromoCard extends StatelessWidget {
  final PromoCode promo;
  final bool selectionMode;
  final VoidCallback? onApply;

  const PromoCard({
    Key? key,
    required this.promo,
    this.selectionMode = false,
    this.onApply,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final expiry = promo.expiryDate.toDate();
    final remaining = promo.usageLimit - promo.usedCount;
    final isPercentage = promo.discountType == "percentage";

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.03),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Section: Info & Values
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Discount Badge Container
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isPercentage
                            ? "${promo.discountValue.toInt()}%"
                            : "₹${promo.discountValue.toInt()}",
                        style: const TextStyle(
                          color: Color(0xFFFF8A00),
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                      const Text(
                        "OFF",
                        style: TextStyle(
                          color: Color(0xFFFF8A00),
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),

                // Title and Code Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8,
                                vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              promo.code,
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          if (promo.firstBookingOnly) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                "NEW USER",
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        promo.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Decorative Dashed Ticket Separator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: List.generate(
                30,
                    (index) =>
                    Expanded(
                      child: Container(
                        color: index % 2 == 0 ? Colors.transparent : Colors.grey
                            .shade200,
                        height: 1.5,
                      ),
                    ),
              ),
            ),
          ),

          // Bottom Details & Actions Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Horizontal Quick Meta Metadata
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMetaRow(Icons.shopping_bag_outlined,
                        "Min Order: ₹${promo.minOrderValue.toInt()}",
                        Colors.grey.shade600),
                    _buildMetaRow(Icons.calendar_today_outlined,
                        "Valid till: ${DateFormat('dd MMM').format(expiry)}",
                        Colors.grey.shade600),
                  ],
                ),

                const SizedBox(height: 12),
                _buildMetaRow(Icons.verified_user_outlined,
                    "Max Discount: ₹${promo.maxDiscount.toInt()}",
                    Colors.green.shade700),

                // Applicable Tags Section
                if (promo.applicableServices.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: promo.applicableServices.map((e) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Text(
                          serviceName(e),
                          style: TextStyle(color: Colors.grey.shade700,
                              fontSize: 12,
                              fontWeight: FontWeight.w500),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                const SizedBox(height: 16),

                // Primary Actions Block
                Row(
                  children: [
                    Text(
                      "$remaining uses left",
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (selectionMode) ...[
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF8A00),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: onApply,
                        child: const Text("Apply Coupon",
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ] else
                      ...[
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFF8A00),
                            side: const BorderSide(color: Color(0xFFFF8A00)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text("Copy Code",
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          onPressed: () {
                            FlutterClipboard.copy(promo.code);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                content: Text('Code "${promo
                                    .code}" copied to clipboard!'),
                              ),
                            );
                          },
                        ),
                      ]
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}