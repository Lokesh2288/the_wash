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

  static const Color primaryAccent = Color(0xFF101010);
  static const Color brandOrange = Color(0xFFFF8A00);

  @override
  Widget build(BuildContext context) {
    final bool isSuccess = data["status"] == "success";
    final amount = data["amount"] ?? 0;
    final bookingTitle = data["bookingTitle"] ?? "Service Booking";
    final paymentMethod = data["paymentMethod"] ?? "UPI";
    final transactionId = data["paymentId"] ?? "N/A";
    final bookingId = data["bookingId"] ?? "N/A";

    final createdAt = data["createdAt"] != null
        ? data["createdAt"].toDate()
        : null;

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
                        bookingTitle,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: primaryAccent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        createdAt != null
                            ? DateFormat("EEEE, dd MMM yyyy • hh:mm a")
                            .format(createdAt)
                            : "-",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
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
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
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
                            color: isSuccess
                                ? const Color(0xFFF0FDF4)
                                : const Color(0xFFFEF2F2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isSuccess
                                ? Icons.check_circle_rounded
                                : Icons.error_rounded,
                            color: isSuccess
                                ? const Color(0xFF15803D)
                                : const Color(0xFFB91C1C),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isSuccess
                                    ? "Payment Successful"
                                    : "Payment Failed",
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: primaryAccent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isSuccess
                                    ? "Transaction processed successfully."
                                    : "Transaction could not be completed.",
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: Colors.grey.shade600,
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
                    title: "Amount Paid",
                    value: "₹${amount.toStringAsFixed(2)}",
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
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                )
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
                if (isSuccess)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {},
                          icon: const Icon(
                              Icons.help_outline_rounded, size: 18),
                          label: const Text("Get Support"),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: primaryAccent,
                            side: BorderSide(color: Colors.grey.shade300),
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
                            side: BorderSide(color: Colors.grey.shade300),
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
                      onPressed: () async {
                        final supportService = SupportTicketService();

                        final activeTicket = await supportService
                            .getActiveTicketForBooking(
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
                      },
                      icon: const Icon(Icons.help_outline_rounded, size: 18),
                      label: const Text("Get Support"),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: primaryAccent,
                        side: BorderSide(color: Colors.grey.shade300),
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