import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'booking_details_page.dart';

class PaymentPage extends StatefulWidget {
  final String bookingId;
  final double subtotal;
  final double cgst;
  final double sgst;
  final double amount;
  final bool taxEnabled;
  final double cgstPercent;
  final double sgstPercent;
  final double igst;
  final double gstPercent;

  final double packageDiscount;
  final double promoDiscount;

  const PaymentPage({
    super.key,
    required this.bookingId,
    required this.amount,
    required this.cgst,
    required this.sgst,
    required this.subtotal,
    this.taxEnabled = true,
    this.cgstPercent = 9,
    this.sgstPercent = 9,
    this.igst = 0,
    this.gstPercent = 18,
    this.packageDiscount = 0,
    this.promoDiscount = 0,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  bool useRewards = false;
  bool agreeTerms = false;
  String? paymentMethod = "UPI";
  String? userEmail;
  String? userPhone;
  late Razorpay _razorpay;

  // Modernized method list with icons
  final List<Map<String, dynamic>> methods = [
    {"name": "UPI", "icon": Icons.account_balance_wallet_outlined},
    {"name": "Credit / Debit Card", "icon": Icons.credit_card_outlined},
  ];

  double get finalPrice => widget.amount;

  String generateInvoiceId() {
    final now = DateTime.now();

    return "INV"
        "${now.year}"
        "${now.month.toString().padLeft(2, '0')}"
        "${now.day.toString().padLeft(2, '0')}"
        "-"
        "${now.millisecondsSinceEpoch}";
  }

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    loadUserData();
  }

  // ... [Keep your existing loadUserData, openCheckout, and Handlers as they are] ...
  Future<void> loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance.collection("users").doc(
        user.uid).get();
    if (doc.exists) {
      setState(() {
        userEmail = doc.data()?["email"] ?? "";
        userPhone = doc.data()?["phone"] ?? "";
      });
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {

    /// 🚨 VALIDATION
    if (response.paymentId == null ||
        response.paymentId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Payment not completed properly",
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.fixed,
        ),
      );

      return;
    }

    debugPrint(
      "✅ PAYMENT SUCCESS: ${response.paymentId}",
    );

    final invoiceId = generateInvoiceId();

    final bookingRef = FirebaseFirestore.instance
        .collection("bookings")
        .doc(widget.bookingId);

    final invoiceRef = FirebaseFirestore.instance
        .collection("invoices")
        .doc(invoiceId);

    /// 🔥 GET BOOKING DETAILS
    final bookingSnapshot =
    await bookingRef.get();

    final bookingData =
    bookingSnapshot.data()
    as Map<String, dynamic>;

    /// 🔥 DYNAMIC BOOKING TITLE
    final String bookingTitle =
        bookingData["serviceName"] ??
            bookingData["packageName"] ??
            "Service Booking";

    /// ✅ STORE TRANSACTION HISTORY
    await bookingRef
        .collection("transactions")
        .add({

      /// USER
      "userId":
      FirebaseAuth.instance.currentUser!.uid,

      /// BOOKING
      "bookingId": widget.bookingId,
      "bookingTitle": bookingTitle,

      /// STATUS
      "status": "success",
      "paymentStatus": "paid",

      /// PAYMENT
      "paymentMethod": paymentMethod,
      "paymentId": response.paymentId,
      "orderId": response.orderId,
      "signature": response.signature,

      /// AMOUNT
      "amount": widget.amount,

      /// TIME
      "createdAt":
      FieldValue.serverTimestamp(),
    });

    await invoiceRef.set({

      /// IDS
      "invoiceId": invoiceId,
      "bookingId": widget.bookingId,

      /// USER
      "userId": FirebaseAuth.instance.currentUser!.uid,

      /// CUSTOMER
      "customerName": bookingData["name"] ?? "",
      "customerPhone": bookingData["phone"] ?? "",
      "customerAddress": bookingData["address"] ?? "",

      /// SERVICE
      "serviceName": bookingData["serviceName"],
      "packageName": bookingData["packageName"],

      /// AMOUNTS
      "subtotal": widget.subtotal,
      "packageDiscount": widget.packageDiscount,
      "promoDiscount": widget.promoDiscount,
      "cgst": widget.cgst,
      "sgst": widget.sgst,
      "igst": widget.igst,
      "gstPercentage": widget.gstPercent,
      "taxEnabled": widget.taxEnabled,
      "taxSettingsSnapshot": {
        "taxEnabled": widget.taxEnabled,
        "gstPercent": widget.gstPercent,
        "cgstPercent": widget.cgstPercent,
        "sgstPercent": widget.sgstPercent,
      },
      "totalAmount": widget.amount,

      /// PAYMENT
      "paymentStatus": "paid",
      "paymentMethod": paymentMethod,
      "paymentId": response.paymentId,
      "orderId": response.orderId,
      "signature": response.signature,

      /// STATUS
      "invoiceStatus": "generated",

      /// TIMESTAMPS
      "createdAt": FieldValue.serverTimestamp(),
      "paidAt": FieldValue.serverTimestamp(),

      /// OPTIONAL
      "pdfUrl": "",
    });


    /// ✅ UPDATE MAIN BOOKING
    await bookingRef.update({

      "status": "completed",
      "isActive": true,

      "subtotal": widget.subtotal,
      "packageDiscount": widget.packageDiscount,
      "promoDiscount": widget.promoDiscount,
      "cgst": widget.cgst,
      "sgst": widget.sgst,
      "igst": widget.igst,
      "gstPercentage": widget.gstPercent,
      "taxEnabled": widget.taxEnabled,
      "amountPaid": widget.amount,

      /// latest payment info
      "paymentStatus": "paid",
      "paymentMethod": paymentMethod,
      "paymentId": response.paymentId,
      "orderId": response.orderId,
      "signature": response.signature,
      "amountPaid": widget.amount,

      "invoiceId": invoiceId,

      /// verification
      "paymentVerified": false,

      /// timestamps
      "paidAt":
      FieldValue.serverTimestamp(),
    });

    /// ✅ GREEN SUCCESS SNACKBAR
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Payment Successful"),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.fixed,
      ),
    );

    /// ✅ REDIRECT TO BOOKING DETAILS PAGE
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BookingDetailsPage(
              bookingId: widget.bookingId,
            ),
      ),
    );
  }

  void _handlePaymentError(PaymentFailureResponse response) async {
    debugPrint(
      "❌ PAYMENT FAILED: "
          "${response.code} - ${response.message}",
    );

    String errorReason = "failed";

    String userMessage =
        "Payment failed. Please try again.";

    /// 🎯 Detect failure reason
    if (response.code ==
        Razorpay.PAYMENT_CANCELLED) {
      errorReason = "cancelled";

      userMessage =
      "Payment cancelled by user";
    } else if ((response.message ?? "")
        .toLowerCase()
        .contains("network")) {
      errorReason = "network_error";

      userMessage =
      "Network issue. Check your connection.";
    } else if ((response.message ?? "")
        .toLowerCase()
        .contains("insufficient")) {
      errorReason =
      "insufficient_balance";

      userMessage =
      "Insufficient balance";
    } else if ((response.message ?? "")
        .toLowerCase()
        .contains("timeout")) {
      errorReason = "timeout";

      userMessage =
      "Payment timeout. Try again.";
    }

    final bookingRef =
    FirebaseFirestore.instance
        .collection("bookings")
        .doc(widget.bookingId);

    /// 🔥 GET BOOKING DETAILS
    final bookingSnapshot =
    await bookingRef.get();

    final bookingData =
    bookingSnapshot.data()
    as Map<String, dynamic>;

    /// 🔥 DYNAMIC BOOKING TITLE
    final String bookingTitle =
        bookingData["serviceName"] ??
            bookingData["packageName"] ??
            "Service Booking";

    /// ✅ SAVE FAILED TRANSACTION
    await bookingRef
        .collection("transactions")
        .add({

      /// USER
      "userId":
      FirebaseAuth.instance.currentUser!.uid,

      /// BOOKING
      "bookingId": widget.bookingId,
      "bookingTitle": bookingTitle,

      /// STATUS
      "status": "failed",
      "paymentStatus": "failed",

      /// PAYMENT
      "paymentMethod": paymentMethod,

      /// FAILURE INFO
      "errorReason": errorReason,
      "errorCode": response.code,
      "errorMessage": response.message,

      /// AMOUNT
      "amount": widget.amount,

      /// TIME
      "createdAt":
      FieldValue.serverTimestamp(),
    });

    /// ✅ UPDATE MAIN BOOKING
    await bookingRef.update({

      "paymentStatus": "failed",
      "paymentMethod": paymentMethod,

      /// latest error
      "paymentError": errorReason,
      "paymentErrorCode": response.code,
      "paymentErrorMessage":
      response.message,

      "paymentVerified": false,
      "lastFailedAt":
      FieldValue.serverTimestamp(),
    });

    /// ✅ RED SNACKBAR
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(userMessage),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.fixed,
      ),
    );

    /// ✅ REDIRECT TO PAYMENT PAGE
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) =>
              PaymentPage(
                bookingId: widget.bookingId,
                amount: widget.amount,
                subtotal: widget.subtotal,
                cgst: widget.cgst,
                sgst: widget.sgst,
                packageDiscount: widget.packageDiscount,
                promoDiscount: widget.promoDiscount,
              )
      ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {}

  Future<void> openCheckout() async {
    try {
      /// 🔥 CALL FIREBASE FUNCTION
      final result = await FirebaseFunctions.instance
          .httpsCallable("createRazorpayOrder")
          .call({

        "amount": (widget.amount * 100).toInt(),
      });

      final data = result.data;

      if (data["success"] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data["message"]),
            backgroundColor: Colors.red,
          ),
        );

        return;
      }

      final orderId = data["orderId"];

      /// 🔥 OPEN RAZORPAY
      var options = {

        'key': 'rzp_test_SrdK5588uLYlHA',

        'amount': (widget.amount * 100).toInt(),

        'name': 'The Wash',

        'description': 'Service Booking Payment',

        'order_id': orderId,

        'prefill': {
          'contact': userPhone,
          'email': userEmail,
        },

        'theme': {
          'color': '#FF8A00',
        }
      };

      _razorpay.open(options);
    } catch (e) {
      debugPrint("RAZORPAY ERROR: $e");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Unable to start payment"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _completeCashPayment() async {
    await FirebaseFirestore.instance.collection("bookings").doc(
        widget.bookingId).update({
      "status": "confirmed",
      "paymentStatus": "pending",
      "paymentMethod": "Cash on Service",
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF8A00);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
        title: const Text("Checkout",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -5))
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Checkbox(
                  value: agreeTerms,
                  activeColor: primaryColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                  onChanged: (v) => setState(() => agreeTerms = v!),
                ),
                const Text("I agree to the ", style: TextStyle(fontSize: 13)),
                const Text("Terms and Conditions", style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: primaryColor)),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: Container(
                decoration: BoxDecoration(
                  gradient: (agreeTerms && paymentMethod != null)
                      ? const LinearGradient(
                    colors: [
                      Color(0xFFFF8A00),
                      Color(0xFFFF5E00),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                      : null,
                  color: (agreeTerms && paymentMethod != null)
                      ? null
                      : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF8A00).withOpacity(0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: (agreeTerms && paymentMethod != null)
                      ? () {
                    if (paymentMethod == "Cash on Service") {
                      _completeCashPayment();
                    } else {
                      openCheckout();
                    }
                  }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    "Pay ₹${finalPrice.toStringAsFixed(0)}",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            // --- REWARDS SECTION ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF2D3436), Color(0xFF000000)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const Icon(
                      Icons.stars_rounded, color: Colors.amber, size: 30),
                  const SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text("Referral Points", style: TextStyle(
                          color: Colors.white70, fontSize: 12)),
                      Text("1,250 Points", style: TextStyle(color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Spacer(),
                  Switch(
                    value: useRewards,
                    activeColor: Colors.amber,
                    onChanged: (v) => setState(() => useRewards = v),
                  )
                ],
              ),
            ),
            const SizedBox(height: 30),
            // --- PAYMENT METHODS ---
            const Text("Payment Method",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            ...methods.map((method) {
              bool isSelected = paymentMethod == method['name'];
              return GestureDetector(
                onTap: () => setState(() => paymentMethod = method['name']),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isSelected ? primaryColor : Colors
                        .transparent, width: 2),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4))
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(method['icon'], color: isSelected
                          ? primaryColor
                          : Colors.grey),
                      const SizedBox(width: 15),
                      Text(method['name'], style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight
                              .normal, fontSize: 16)),
                      const Spacer(),
                      if (isSelected) const Icon(
                          Icons.check_circle, color: primaryColor)
                    ],
                  ),
                ),
              );
            }).toList(),
            const SizedBox(height: 30),
            // --- BILL DETAILS ---
            const Text("Bill Details",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  _priceRow(
                    "Subtotal",
                    "₹${widget.subtotal.toStringAsFixed(2)}",
                  ),

                  if (widget.packageDiscount > 0)
                    _priceRow(
                      "Package Discount",
                      "-₹${widget.packageDiscount.toStringAsFixed(2)}",
                      isDiscount: true,
                    ),

                  if (widget.promoDiscount > 0)
                    _priceRow(
                      "Promo Discount",
                      "-₹${widget.promoDiscount.toStringAsFixed(2)}",
                      isDiscount: true,
                    ),

                  if (widget.taxEnabled && widget.igst > 0)
                    _priceRow(
                      "IGST (${widget.gstPercent.toStringAsFixed(0)}%)",
                      "₹${widget.igst.toStringAsFixed(2)}",
                    )
                  else if (widget.taxEnabled && (widget.cgst > 0 || widget.sgst > 0)) ...[
                    _priceRow(
                      "CGST (${widget.cgstPercent.toStringAsFixed(1)}%)",
                      "₹${widget.cgst.toStringAsFixed(2)}",
                    ),
                    _priceRow(
                      "SGST (${widget.sgstPercent.toStringAsFixed(1)}%)",
                      "₹${widget.sgst.toStringAsFixed(2)}",
                    ),
                  ],

                  if (useRewards) _priceRow(
                      "Points Discount", "-₹50.00", isDiscount: true),

                  const Divider(height: 30),

                  _priceRow(
                      "Total Amount", "₹${widget.amount.toStringAsFixed(2)}"),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(String label, String value,
      {bool isTotal = false, bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              color: Colors.grey.shade600)),
          Text(value, style: TextStyle(fontSize: isTotal ? 18 : 14,
              fontWeight: FontWeight.bold,
              color: isDiscount ? Colors.green : Colors.black)),
        ],
      ),
    );
  }
}