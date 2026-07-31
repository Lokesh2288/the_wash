import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TransactionCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;

  const TransactionCard({
    super.key,
    required this.data,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final String status = (data["status"] ?? "pending")
        .toString()
        .toLowerCase();
    final double amount = (data["amount"] ?? 0).toDouble();
    final String bookingTitle = data["bookingTitle"] ?? "Service Booking";
    final String paymentMethod = data["paymentMethod"] ?? "UPI";
    final String transactionId = data["paymentId"] ?? "N/A";

    final DateTime? createdAt = data["createdAt"] != null
        ? (data["createdAt"] as Timestamp).toDate()
        : null;

    // Truncate transaction ID safely
    final String shortTxnId = transactionId.length > 8
        ? "${transactionId.substring(0, 8)}..."
        : transactionId;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Payment Method Icon Container
                _buildPaymentIcon(paymentMethod),

                const SizedBox(width: 14),

                // Main Details Section
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bookingTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            createdAt != null
                                ? DateFormat("dd MMM yyyy • hh:mm a").format(
                                createdAt)
                                : "-",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Payment Sub-info Tag
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "$paymentMethod • $shortTxnId",
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // Amount and Status Badge Section
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "₹${amount.toStringAsFixed(2)}",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _buildStatusBadge(status),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Modern Payment Method Icon
  Widget _buildPaymentIcon(String method) {
    IconData icon = Icons.account_balance_wallet_rounded;
    Color iconColor = const Color(0xFF2563EB); // Default Blue
    Color bgColor = const Color(0xFFEFF6FF);

    switch (method.toLowerCase()) {
      case "upi":
        icon = Icons.qr_code_scanner_rounded;
        iconColor = const Color(0xFF16A34A);
        bgColor = const Color(0xFFF0FDF4);
        break;
      case "card":
      case "credit card":
      case "debit card":
        icon = Icons.credit_card_rounded;
        iconColor = const Color(0xFF9333EA);
        bgColor = const Color(0xFFFAF5FF);
        break;
      case "wallet":
        icon = Icons.account_balance_wallet_rounded;
        iconColor = const Color(0xFFEA580C);
        bgColor = const Color(0xFFFF7ED);
        break;
      case "cash":
        icon = Icons.payments_rounded;
        iconColor = const Color(0xFF059669);
        bgColor = const Color(0xFFECFDF5);
        break;
    }

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        size: 22,
        color: iconColor,
      ),
    );
  }

  // Modern Status Chip Badge
  Widget _buildStatusBadge(String status) {
    Color textColor;
    Color bgColor;
    String label;

    switch (status) {
      case "success":
      case "completed":
        textColor = const Color(0xFF15803D);
        bgColor = const Color(0xFFDCFCE7);
        label = "Successful";
        break;
      case "failed":
        textColor = const Color(0xFFB91C1C);
        bgColor = const Color(0xFFFEE2E2);
        label = "Failed";
        break;
      case "pending":
      case "processing":
      default:
        textColor = const Color(0xFFB45309);
        bgColor = const Color(0xFFFEF3C7);
        label = "Pending";
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: 10,
        ),
      ),
    );
  }
}