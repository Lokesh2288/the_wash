import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dotted_border/dotted_border.dart';
import 'booking_details_page.dart';

class BookingScreen extends StatefulWidget {
  final String? serviceId;
  final String? packageId;
  final Map<String, dynamic>? packageData;
  final List<String>? addons;
  final String? slot;
  final DateTime? date;
  final Map<String, dynamic>? address;

  const BookingScreen({
    super.key,
    this.serviceId,
    this.packageId,
    this.packageData,
    this.addons,
    this.slot,
    this.date,
    this.address,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {

  String? selectedServiceId;
  String? selectedServiceName;
  String? selectedPackageId;
  Map<String, dynamic>? selectedPackage;

  List<String> selectedAddons = [];
  Map<String, int> addonPrices = {};

  DateTime selectedDate = DateTime.now();
  String selectedSlot = "";
  bool isLoading = false;

  int totalAmount = 0;

  final TextEditingController _addressController = TextEditingController();

  final List<String> timeSlots = [
    "10 AM",
    "12 PM",
    "2 PM",
    "4 PM",
    "09:00 AM",
    "10:00 AM",
    "11:00 AM",
    "12:00 PM",
    "02:00 PM",
    "04:00 PM",
  ];

  @override
  void initState() {
    super.initState();
    selectedServiceId = widget.serviceId;
    selectedServiceName = widget.serviceId;
    selectedPackageId = widget.packageId;
    selectedPackage = widget.packageData;
    selectedAddons = widget.addons ?? [];
    selectedSlot = widget.slot ?? "";
    selectedDate = widget.date ?? DateTime.now();

    if (widget.address != null) {
      if (widget.address!.containsKey("address")) {
        _addressController.text = widget.address!["address"] ?? "";
      } else if (widget.address!.containsKey("houseNo")) {
        _addressController.text =
        "${widget.address!["houseNo"]}, ${widget.address!["area"]}, ${widget
            .address!["city"]}, ${widget.address!["state"]} - ${widget
            .address!["pincode"]}";
      }
    }

    calculateTotal();
    fetchAddonPrices();
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  /// Fetch addon prices to calculate total correctly
  Future<void> fetchAddonPrices() async {
    if (selectedServiceId == null) return;

    final snap = await FirebaseFirestore.instance
        .collection("services")
        .doc(selectedServiceId)
        .collection("addons")
        .get();

    Map<String, int> prices = {};
    for (var doc in snap.docs) {
      prices[doc.id] = doc.data()["price"] ?? 0;
    }

    if (mounted) {
      setState(() {
        addonPrices = prices;
      });
      calculateTotal();
    }
  }

  /// Calculate total
  void calculateTotal() {
    if (selectedPackage == null) return;

    int price = selectedPackage!["price"] ?? 0;

    for (var addon in selectedAddons) {
      price += addonPrices[addon] ?? 0;
    }

    setState(() {
      totalAmount = price;
    });
  }

  /// Auto select first package
  Future<void> autoSelectFirstPackage() async {
    if (selectedServiceId == null) return;

    final snap = await FirebaseFirestore.instance
        .collection("services")
        .doc(selectedServiceId)
        .collection("packages")
        .limit(1)
        .get();

    if (snap.docs.isNotEmpty) {
      final doc = snap.docs.first;

      setState(() {
        selectedPackageId = doc.id;
        selectedPackage = doc.data();
      });

      calculateTotal();
    }
  }

  /// Save booking
  Future<void> _saveBooking() async {
    if (selectedServiceId == null ||
        selectedPackageId == null ||
        selectedSlot.isEmpty ||
        _addressController.text
            .trim()
            .isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all details")),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User not logged in")),
      );
      return;
    }

    setState(() => isLoading = true);

    DocumentReference bookingDoc =
    await FirebaseFirestore.instance.collection("bookings").add({
      "userId": user.uid,
      "serviceId": selectedServiceId,
      "serviceName": selectedServiceName,
      "packageId": selectedPackageId,
      "addons": selectedAddons,
      "serviceDate": Timestamp.fromDate(selectedDate),
      "timeSlot": selectedSlot,
      "address": _addressController.text.trim(),
      "totalAmount": totalAmount,
      "status": "pending",
      "paymentStatus": "pending",
      "bookingDate": FieldValue.serverTimestamp(),
    });

    setState(() => isLoading = false);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BookingDetailsPage(bookingId: bookingDoc.id),
      ),
    );
  }

  /// Pick date
  Future<void> _pickDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Booking"),
        backgroundColor: const Color(0xFFFF6F00),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// SERVICE
            const Text(
              "Select Service",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("services")
                  .where("isActive", isEqualTo: true)
                  .snapshots(),

              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const CircularProgressIndicator();
                }

                final services = snapshot.data!.docs;

                return DropdownButtonFormField<String>(
                  value: selectedServiceId,

                  items: services.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;

                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text(data["name"] ?? ""),
                    );
                  }).toList(),

                  onChanged: (value) async {
                    setState(() {
                      selectedServiceId = value;
                      selectedPackageId = null;
                      selectedAddons.clear();
                      totalAmount = 0;
                    });

                    await autoSelectFirstPackage();
                    await fetchAddonPrices();
                  },

                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 25),

            /// PACKAGE
            if (selectedServiceId != null)
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection("services")
                    .doc(selectedServiceId)
                    .collection("packages")
                    .snapshots(),

                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      const Text(
                        "Select Package",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 10),

                      Column(
                        children: snapshot.data!.docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;

                          return RadioListTile<String>(
                            activeColor: Colors.orange,
                            title: Text(data["name"] ?? ""),
                            subtitle: Text("₹${data["price"] ?? 0}"),
                            value: doc.id,
                            groupValue: selectedPackageId,

                            onChanged: (value) {
                              setState(() {
                                selectedPackageId = value;
                                selectedPackage = data;
                              });

                              calculateTotal();
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  );
                },
              ),

            const SizedBox(height: 20),

            /// TIME SLOT
            const Text(
              "Select Time Slot",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 15),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: timeSlots.length,

              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 3,
              ),

              itemBuilder: (context, index) {
                final slot = timeSlots[index];
                bool isSelected = selectedSlot == slot;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedSlot = slot;
                    });
                  },

                  child: Container(
                    alignment: Alignment.center,

                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFFF6F00)
                          : Colors.grey.shade200,

                      borderRadius: BorderRadius.circular(20),
                    ),

                    child: Text(
                      slot,
                      style: TextStyle(
                        color:
                        isSelected ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 25),

            /// ADDRESS
            const Text(
              "Address",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: _addressController,
              maxLines: 2,

              decoration: InputDecoration(
                hintText: "Enter full address",

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 30),

            /// PAYMENT
            DottedBorder(
              borderType: BorderType.RRect,
              radius: const Radius.circular(12),
              dashPattern: const [6, 3],
              color: Colors.grey,
              strokeWidth: 1,
              child: Container(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Base Fare"),
                        Text("₹$totalAmount"),
                      ],
                    ),

                    const SizedBox(height: 15),

                    const Divider(),

                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Total Fare",
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          "₹$totalAmount",
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFF6F00),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// BUTTON
            SizedBox(
              width: double.infinity,
              height: 50,

              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6F00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),

                onPressed: isLoading ? null : _saveBooking,

                child: isLoading
                    ? const CircularProgressIndicator(
                    color: Colors.white)
                    : const Text("Proceed to Pay"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}