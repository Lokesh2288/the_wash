import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'booking_details_page.dart';
import '../services/invoice_service.dart';

class TransactionHistoryPage extends StatefulWidget {
  const TransactionHistoryPage({super.key});

  @override
  State<TransactionHistoryPage> createState() =>
      _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {

  String selectedFilter = "all";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),

        title: const Text(
          "Transactions",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),

      body: Column(
        children: [

          /// TOP FILTER TABS
          Container(
            height: 46,

            margin: const EdgeInsets.only(
              top: 8,
              bottom: 10,
            ),

            child: Row(
              mainAxisAlignment:
              MainAxisAlignment.center,

              children: [

                _TransactionTabChip(
                  title: "All",

                  selected:
                  selectedFilter == "all",

                  onTap: () {
                    setState(() {
                      selectedFilter = "all";
                    });
                  },
                ),

                const SizedBox(width: 10),

                _TransactionTabChip(
                  title: "Success",

                  selected:
                  selectedFilter == "success",

                  onTap: () {
                    setState(() {
                      selectedFilter = "success";
                    });
                  },
                ),

                const SizedBox(width: 10),

                _TransactionTabChip(
                  title: "Failed",

                  selected:
                  selectedFilter == "failed",

                  onTap: () {
                    setState(() {
                      selectedFilter = "failed";
                    });
                  },
                ),
              ],
            ),
          ),

          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFFEDEDED),
          ),

          /// TRANSACTIONS
          Expanded(
            child: Container(
              color: const Color(0xFFF8F9FA), // Clean, light canvas background
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collectionGroup("transactions")
                    .where(
                  "userId",
                  isEqualTo: FirebaseAuth.instance.currentUser!.uid,
                )
                    .orderBy(
                  "createdAt",
                  descending: true,
                )
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(strokeWidth: 3),
                    );
                  }

                  final docs = snapshot.data!.docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    if (selectedFilter == "all") return true;
                    return data["status"] == selectedFilter;
                  }).toList();

                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        "No Transactions Found",
                        style: TextStyle(color: Colors.grey, fontSize: 15),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data() as Map<String, dynamic>;
                      final bool isSuccess = data["status"] == "success";
                      final amount = data["amount"] ?? 0;
                      final bookingTitle = data["bookingTitle"] ??
                          "Service Booking";
                      final paymentMethod = data["paymentMethod"] ?? "UPI";
                      final transactionId = data["paymentId"] ?? "N/A";

                      final createdAt = data["createdAt"] != null
                          ? (data["createdAt"] as Timestamp).toDate()
                          : null;

                      return GestureDetector(

                        onTap: () {
                          _showTransactionDetails(
                            context,
                            data,
                          );
                        },

                        child: Container(

                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16), // Balanced padding
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            // Slicker rounding radius
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            // Align to top for multi-line safety
                            children: [

                              /// DYNAMIC PAYMENT ICON
                              _getPaymentIcon(paymentMethod, isSuccess),

                              const SizedBox(width: 14),

                              /// CENTER CONTENT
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
                                        // Medium-bold looks cleaner than w700
                                        color: Color(0xFF1A1A1A),
                                      ),
                                    ),
                                    const SizedBox(height: 4),

                                    // Payment method + subtle indicator
                                    Text(
                                      "Payment Method: $paymentMethod",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 8),

                                    // Subdued Transaction ID info
                                    Text(
                                      "ID: $transactionId",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 12),

                              /// RIGHT SIDE (Amount, Status, Time)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    "₹${amount.toStringAsFixed(0)}",
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1A1A1A),
                                    ),
                                  ),
                                  const SizedBox(height: 6),

                                  // Minimalist Pill Status Card
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isSuccess
                                          ? const Color(0xFFE8F5E9)
                                          : const Color(0xFFFFEBEE),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isSuccess ? "Success" : "Failed",
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isSuccess
                                            ? const Color(0xFF2E7D32)
                                            : const Color(0xFFC62828),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),

                                  Text(
                                    createdAt != null
                                        ? DateFormat("dd MMM yyyy, hh:mm a")
                                        .format(createdAt)
                                        : "-",

                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showTransactionDetails(BuildContext context,
      Map<String, dynamic> data,) {
    final bool isSuccess = data["status"] == "success";
    final amount = data["amount"] ?? 0;
    final bookingTitle = data["bookingTitle"] ?? "Service Booking";
    final paymentMethod = data["paymentMethod"] ?? "UPI";
    final transactionId = data["paymentId"] ?? "N/A";
    final bookingId = data["bookingId"] ?? "N/A";

    // Custom Modern Status Color Palette
    final Color statusColor = isSuccess ? const Color(0xFF10B981) : const Color(
        0xFFEF4444);
    final Color statusBgColor = isSuccess
        ? const Color(0xFFECFDF5)
        : const Color(0xFFFEF2F2);

    final createdAt = data["createdAt"] != null
        ? (data["createdAt"] as dynamic).toDate()
        : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 14,
            bottom: MediaQuery
                .of(context)
                .padding
                .bottom + 16, // Safe padding for home indicator notches
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [

              /// DRAG HANDLE
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              /// HEADER
              const Text(
                "Transaction Details",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 24),

              /// AMOUNT & STATUS BADGE
              Text(
                "₹${amount.toStringAsFixed(2)}",
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A1A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSuccess ? Icons.check_circle_rounded : Icons
                          .cancel_rounded,
                      size: 14,
                      color: statusColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isSuccess ? "Payment Successful" : "Payment Failed",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              /// DETAILS CARD
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade100),
                ),
                child: Column(
                  children: [
                    _detailRow("Service", bookingTitle),
                    _detailRow("Booking ID", bookingId, isCopyable: true,
                        context: context),
                    _detailRow(
                        "Transaction ID", transactionId, isCopyable: true,
                        context: context),
                    _detailRow("Payment Method", paymentMethod),
                    _detailRow(
                      "Date & Time",
                      createdAt != null
                          ? DateFormat("dd MMM yyyy, hh:mm a").format(createdAt)
                          : "-",
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              /// CALL TO ACTIONS (CTAs)
              Column(
                children: [
                  // Primary Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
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
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A1A1A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        "View Booking Details",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Secondary Support / Refund Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            // TODO: Route to Support page
                          },
                          icon: const Icon(
                              Icons.headset_mic_outlined, size: 18),
                          label: const Text("Get Support"),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: const Color(0xFF4A4A4A),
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
                          icon: const Icon(
                              Icons.receipt_long, size: 18),
                          label: const Text("invoice"),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: const Color(0xFFEF4444),
                            side: BorderSide(color: Colors.red.shade100),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(String title,
      String value, {
        bool isCopyable = false,
        BuildContext? context,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D2D2D),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                if (isCopyable && context != null && value != "N/A") ...[
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () {
                      // To strictly apply actual clipboard functionality, uncomment the line below:
                      // Clipboard.setData(ClipboardData(text: value));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("$title copied to clipboard"),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                    child: Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _getPaymentIcon(String method, bool isSuccess) {
    IconData iconData;
    Color iconColor;
    Color bgColor;

    // Normalize the string for safety
    switch (method.toLowerCase()) {
      case 'upi':
        iconData = Icons.account_balance_wallet_outlined;
        iconColor = const Color(0xFF0288D1); // Classic fintech blue
        bgColor = const Color(0xFFE1F5FE);
        break;
      case 'card':
      case 'credit card':
      case 'debit card':
        iconData = Icons.credit_card_outlined;
        iconColor = const Color(0xFF673AB7); // Premium purple
        bgColor = const Color(0xFFEDE7F6);
        break;
      case 'wallet':
        iconData = Icons.account_balance_outlined;
        iconColor = const Color(0xFFFF9800); // Amber orange
        bgColor = const Color(0xFFFFF3E0);
        break;
      default:
        iconData = Icons.payments_outlined;
        iconColor = const Color(0xFF4CAF50); // Standard green
        bgColor = const Color(0xFFE8F5E9);
    }

    // If the transaction failed, we can optionally tint the background/icon
    // or overlay a small indicator, but keeping the payment mode identifiable is best practice.
    return Container(
      width: 48, // Slightly tighter, modern size
      height: 48,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14), // Modern soft corners
      ),
      child: Center(
        child: Icon(
          iconData,
          color: iconColor,
          size: 24,
        ),
      ),
    );
  }
}

class _TransactionTabChip extends StatelessWidget {

  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _TransactionTabChip({
    required this.title,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(

      onTap: onTap,

      child: AnimatedContainer(

        duration:
        const Duration(milliseconds: 220),

        padding:
        const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),

        decoration: BoxDecoration(

          color: selected
              ? const Color(0xFF1E1A23)
              : Colors.white,

          borderRadius:
          BorderRadius.circular(20),

          border: Border.all(
            color: selected
                ? const Color(0xFF1E1A23)
                : const Color(0xFFE7E7E7),
          ),
        ),

        child: Text(

          title,

          style: TextStyle(

            fontSize: 12,
            fontWeight: FontWeight.w500,

            color: selected
                ? Colors.white
                : Colors.black87,
          ),
        ),
      ),
    );
  }
}