import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TransactionCard extends StatelessWidget {
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _mutedText = Color(0xFF6B7280);
  static const Color _borderColor = Color(0xFFE5E7EB);

  final Map<String, dynamic> data;
  final VoidCallback? onTap;
  final bool isFirstInGroup;
  final bool isLastInGroup;

  const TransactionCard({
    super.key,
    required this.data,
    this.onTap,
    this.isFirstInGroup = true,
    this.isLastInGroup = true,
  });

  String _formatAmount(dynamic rawAmount) {
    if (rawAmount == null) return "₹0";
    if (rawAmount is num) {
      final hasDecimals = rawAmount % 1 != 0;
      final formatter = NumberFormat(
        hasDecimals ? '#,##,##0.00' : '#,##,##0',
        'en_IN',
      );
      return "₹${formatter.format(rawAmount)}";
    }
    final text = rawAmount.toString().trim();
    if (text.startsWith("₹")) return text;
    final parsed = num.tryParse(text.replaceAll(",", ""));
    if (parsed != null) {
      final hasDecimals = parsed % 1 != 0;
      final formatter = NumberFormat(
        hasDecimals ? '#,##,##0.00' : '#,##,##0',
        'en_IN',
      );
      return "₹${formatter.format(parsed)}";
    }
    return "₹$text";
  }

  String _formatDateTime(dynamic rawDate) {
    if (rawDate == null) return "";
    DateTime? dt;
    if (rawDate is Timestamp) {
      dt = rawDate.toDate();
    } else if (rawDate is DateTime) {
      dt = rawDate;
    }
    if (dt == null) return "";
    return DateFormat("dd MMM yyyy, hh:mm a").format(dt);
  }

  String _formatStatusText(dynamic rawStatus) {
    final status = (rawStatus ?? "").toString().trim();
    if (status.isEmpty) return "";
    return status[0].toUpperCase() + status.substring(1).toLowerCase();
  }

  Color _statusColor(String statusText) {
    switch (statusText.toLowerCase()) {
      case "success":
      case "completed":
      case "cashback":
      case "refund":
        return const Color(0xFF15803D);
      case "failed":
      case "failure":
        return const Color(0xFFDC2626);
      case "pending":
        return const Color(0xFFB45309);
      default:
        return _mutedText;
    }
  }

  String _extractServiceName(Map<String, dynamic> map) {
    const keys = [
      "serviceName",
      "service_name",
      "serviceTitle",
      "service_title",
      "bookingService",
      "booking_service",
      "bookingTitle",
      "booking_title",
      "categoryName",
      "category_name",
      "packageName",
      "package_name",
      "planName",
      "plan_name",
      "service",
      "title",
      "name",
      "description",
    ];

    for (final key in keys) {
      final val = map[key];
      if (val is String) {
        final cleaned = val.trim();
        if (cleaned.isNotEmpty && cleaned.toLowerCase() != "service") {
          return cleaned;
        }
      } else if (val is List && val.isNotEmpty) {
        final names = val
            .map((item) {
          if (item is String) return item.trim();
          if (item is Map) {
            return (item["serviceName"] ??
                item["service_name"] ??
                item["name"] ??
                item["title"] ??
                "")
                .toString()
                .trim();
          }
          return "";
        })
            .where((s) => s.isNotEmpty)
            .toList();
        if (names.isNotEmpty) {
          return names.join(", ");
        }
      } else if (val is Map) {
        final nestedName = (val["serviceName"] ??
            val["service_name"] ??
            val["name"] ??
            val["title"] ??
            "")
            .toString()
            .trim();
        if (nestedName.isNotEmpty) {
          return nestedName;
        }
      }
    }

    for (final nestedKey in [
      "serviceDetails",
      "service_details",
      "booking",
      "bookingDetails",
      "meta",
      "metadata",
    ]) {
      final nested = map[nestedKey];
      if (nested is Map) {
        final nestedName = (nested["serviceName"] ??
            nested["service_name"] ??
            nested["name"] ??
            nested["title"] ??
            "")
            .toString()
            .trim();
        if (nestedName.isNotEmpty) {
          return nestedName;
        }
      }
    }

    return "Service";
  }

  IconData _paymentMethodIcon(String method) {
    final m = method.toLowerCase();
    if (m.contains("upi")) {
      return Icons.qr_code_2_rounded;
    }
    if (m.contains("pay later") || m.contains("later")) {
      return Icons.schedule_send_rounded;
    }
    if (m.contains("wallet") || m.contains("balance")) {
      return Icons.account_balance_wallet_outlined;
    }
    if (m.contains("card") || m.contains("credit") || m.contains("debit")) {
      return Icons.credit_card_rounded;
    }
    if (m.contains("cash") || m.contains("cod") || m.contains("delivery")) {
      return Icons.payments_outlined;
    }
    if (m.contains("bank") ||
        m.contains("netbanking") ||
        m.contains("neft") ||
        m.contains("imps")) {
      return Icons.account_balance_outlined;
    }
    return Icons.receipt_long_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final String method = (data["paymentMethod"] ??
        data["payment_method"] ??
        data["subtitle"] ??
        data["method"] ??
        "")
        .toString()
        .trim();
    final String serviceName = _extractServiceName(data);
    final String dateText = _formatDateTime(data["createdAt"]);
    final String amountText = _formatAmount(data["amount"]);
    final String statusText = _formatStatusText(data["status"]);
    final bool isAutopay = data["isAutopay"] == true ||
        data["autopay"] == true ||
        (data["mode"] ?? "").toString().toLowerCase() == "autopay";

    final Radius topRadius =
    isFirstInGroup ? const Radius.circular(12) : Radius.zero;
    final Radius bottomRadius =
    isLastInGroup ? const Radius.circular(12) : Radius.zero;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: topRadius,
          bottom: bottomRadius,
        ),
        border: Border(
          top: isFirstInGroup
              ? const BorderSide(color: _borderColor)
              : BorderSide.none,
          left: const BorderSide(color: _borderColor),
          right: const BorderSide(color: _borderColor),
          bottom: const BorderSide(color: _borderColor),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.vertical(
            top: topRadius,
            bottom: bottomRadius,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFD1D5DB)),
                  ),
                  child: Icon(
                    _paymentMethodIcon(method),
                    size: 22,
                    color: _inkDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (method.isNotEmpty)
                        Text(
                          method,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _mutedText,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      Text(
                        serviceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          color: _inkDark,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                      if (dateText.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          dateText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _mutedText,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      amountText,
                      style: const TextStyle(
                        fontSize: 15,
                        color: _inkDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (statusText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _statusColor(statusText),
                          height: 1.15,
                        ),
                      ),
                    ],
                    if (isAutopay) ...[
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4E5),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: const Color(0xFFF59E0B),
                            width: 0.7,
                          ),
                        ),
                        child: const Text(
                          "Autopay",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: _mutedText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}