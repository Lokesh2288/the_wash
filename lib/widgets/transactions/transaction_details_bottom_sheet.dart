import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:the_wash/services/support_ticket_service.dart';
import 'package:the_wash/features/support/screens/ticket_details/ticket_details_screen.dart';
import 'package:the_wash/features/support/screens/create_ticket/create_ticket_screen.dart';
import '../../screens/booking_details_page.dart';
import '../../services/invoice_service.dart';
import 'transaction_detail_row.dart';

class TransactionDetailsBottomSheet extends StatelessWidget {
  final Map<String, dynamic> data;

  const TransactionDetailsBottomSheet({
    super.key,
    required this.data,
  });

  static const Color primaryAccent = Color(0xFF1C1C1C);
  static const Color brandOrange = Color(0xFFFF5500);
  static const Color mutedText = Color(0xFF6B7280);
  static const Color borderColor = Color(0xFFE5E7EB);

  String _extractServiceName(Map<String, dynamic> map) {
    const keys = [
      "serviceName",
      "service_name",
      "service",
      "serviceTitle",
      "bookingService",
      "categoryName",
      "bookingTitle",
      "title",
      "description",
    ];

    for (final key in keys) {
      final val = map[key];
      if (val != null) {
        final cleaned = val.toString().trim();
        if (cleaned.isNotEmpty && cleaned.toLowerCase() != "service") {
          return cleaned;
        }
      }
    }

    for (final nestedKey in ["serviceDetails", "booking", "meta"]) {
      final nested = map[nestedKey];
      if (nested is Map<String, dynamic>) {
        final nestedName =
        (nested["name"] ?? nested["serviceName"] ?? nested["title"] ?? "")
            .toString()
            .trim();
        if (nestedName.isNotEmpty) {
          return nestedName;
        }
      }
    }

    return "Service Booking";
  }

  String _formatAmount(dynamic rawAmount) {
    if (rawAmount == null) return "₹0.00";
    if (rawAmount is num) {
      final formatter = NumberFormat('#,##,##0.00', 'en_IN');
      return "₹${formatter.format(rawAmount)}";
    }
    final text = rawAmount.toString().trim();
    final parsed = num.tryParse(text.replaceAll("₹", "").replaceAll(",", ""));
    if (parsed != null) {
      final formatter = NumberFormat('#,##,##0.00', 'en_IN');
      return "₹${formatter.format(parsed)}";
    }
    return text.startsWith("₹") ? text : "₹$text";
  }

  DateTime? _parseDate(dynamic rawDate) {
    if (rawDate == null) return null;
    if (rawDate is Timestamp) return rawDate.toDate();
    if (rawDate is DateTime) return rawDate;
    return null;
  }

  String _normalizedStatus(Map<String, dynamic> map) {
    final raw = (map["status"] ?? map["type"] ?? "")
        .toString()
        .trim()
        .toLowerCase();
    if (raw == "completed") return "success";
    if (raw == "failure") return "failed";
    return raw;
  }

  Future<void> _handleGetSupport(BuildContext context,
      String bookingId,) async {
    final supportService = SupportTicketService();
    final activeTicket = await supportService.getActiveTicketForBooking(
      bookingId: bookingId,
    );

    if (context.mounted) {
      if (activeTicket != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                TicketDetailsScreen(
                  ticketId: activeTicket.id,
                ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                CreateTicketScreen(
                  bookingId: bookingId,
                  bookingNumber: data["bookingNumber"],
                ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String statusKey = _normalizedStatus(data);
    final bool isSuccess = statusKey == "success";
    final bool isFailed = statusKey == "failed";
    final bool isRefund = statusKey == "refund";
    final bool isCashback = statusKey == "cashback";
    final bool isPending = statusKey == "pending";

    final String serviceName = _extractServiceName(data);
    final String formattedAmount = _formatAmount(data["amount"]);
    final String paymentMethod = (data["paymentMethod"] ??
        data["subtitle"] ??
        data["method"] ??
        "UPI")
        .toString()
        .trim();
    final String transactionId =
    (data["paymentId"] ?? data["transactionId"] ?? "N/A").toString();
    final String bookingId = (data["bookingId"] ?? "N/A").toString();
    final DateTime? createdAt = _parseDate(data["createdAt"]);

    String statusTitle;
    String statusSubtitle;
    IconData statusIcon;
    Color iconBg;
    Color iconColor;

    if (isRefund) {
      statusTitle = "Refund Processed";
      statusSubtitle = "Amount has been initiated/credited to your source.";
      statusIcon = Icons.replay_rounded;
      iconBg = const Color(0xFFF0FDF4);
      iconColor = const Color(0xFF15803D);
    } else if (isCashback) {
      statusTitle = "Cashback Credited";
      statusSubtitle = "Reward cashback added to your account.";
      statusIcon = Icons.card_giftcard_rounded;
      iconBg = const Color(0xFFF0FDF4);
      iconColor = const Color(0xFF15803D);
    } else if (isPending) {
      statusTitle = "Payment Pending";
      statusSubtitle = "Transaction is currently in progress.";
      statusIcon = Icons.schedule_rounded;
      iconBg = const Color(0xFFFFFBEB);
      iconColor = const Color(0xFFB45309);
    } else if (isFailed) {
      statusTitle = "Payment Failed";
      statusSubtitle = "Transaction could not be completed.";
      statusIcon = Icons.error_rounded;
      iconBg = const Color(0xFFFEF2F2);
      iconColor = const Color(0xFFB91C1C);
    } else {
      statusTitle = isSuccess ? "Payment Successful" : "Transaction Update";
      statusSubtitle = isSuccess
          ? "Transaction processed successfully."
          : "Status: ${statusKey.isEmpty ? 'Updated' : statusKey}";
      statusIcon = Icons.check_circle_rounded;
      iconBg = const Color(0xFFF0FDF4);
      iconColor = const Color(0xFF15803D);
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),

          /// TOP DRAG HANDLE
          Container(
            width: 46,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 18),

          /// HEADER BAR
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        serviceName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: primaryAccent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        createdAt != null
                            ? DateFormat("EEEE, dd MMM yyyy • hh:mm a")
                            .format(createdAt)
                            : "-",
                        style: const TextStyle(
                          fontSize: 13,
                          color: mutedText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.black87),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    padding: const EdgeInsets.all(8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 20, thickness: 1, color: Color(0xFFF1F1F5)),

          /// CONTENT BODY
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  /// STATUS CARD
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: iconBg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            statusIcon,
                            color: iconColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                statusTitle,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: primaryAccent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                statusSubtitle,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: mutedText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// TRANSACTION DETAILS
                  TransactionDetailRow(
                    title: "Service",
                    value: serviceName,
                  ),
                  TransactionDetailRow(
                    title: "Amount Paid",
                    value: formattedAmount,
                    isBold: true,
                  ),
                  TransactionDetailRow(
                    title: "Transaction ID",
                    value: transactionId,
                    isCopyable: true,
                  ),
                  TransactionDetailRow(
                    title: "Booking Reference",
                    value: bookingId,
                    isCopyable: true,
                  ),
                  TransactionDetailRow(
                    title: "Payment Method",
                    value: paymentMethod,
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          /// BOTTOM BUTTON CONTAINER
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery
                  .of(context)
                  .padding
                  .bottom + 16,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              BookingDetailsPage(
                                bookingId: bookingId,
                              ),
                        ),
                      );
                    },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          "View Booking Details",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (isSuccess || isRefund || isCashback)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _handleGetSupport(context, bookingId),
                          icon: const Icon(
                            Icons.help_outline_rounded,
                            size: 18,
                          ),
                          label: const Text("Get Support"),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: primaryAccent,
                            side: const BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await InvoiceService.generateInvoice(
                              bookingDocId: bookingId,
                            );
                          },
                          icon: const Icon(Icons.receipt_outlined, size: 18),
                          label: const Text("Invoice"),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: primaryAccent,
                            side: const BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _handleGetSupport(context, bookingId),
                      icon: const Icon(Icons.help_outline_rounded, size: 18),
                      label: const Text("Get Support"),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: primaryAccent,
                        side: const BorderSide(color: borderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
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