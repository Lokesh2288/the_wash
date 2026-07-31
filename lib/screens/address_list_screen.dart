import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_address_screen.dart';

class AddressListScreen extends StatefulWidget {
  final bool isSelectionMode;

  const AddressListScreen({
    super.key,
    this.isSelectionMode = false,
  });

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  String? selectedAddressId;
  final user = FirebaseAuth.instance.currentUser!;

  @override
  void initState() {
    super.initState();
    _loadDefaultAddress();
  }

  Future<void> _loadDefaultAddress() async {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    setState(() {
      selectedAddressId = userDoc.data()?['defaultAddressId'];
    });
  }

  // Map icons to labels for a modern feel
  IconData _getLabelIcon(String label) {
    String lowerLabel = label.toLowerCase();
    if (lowerLabel.contains('home')) return Icons.home_rounded;
    if (lowerLabel.contains('work') || lowerLabel.contains('office'))
      return Icons.work_rounded;
    return Icons.location_on_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      // Softer background
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isSelectionMode ? "Select Address" : "Saved Addresses",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),

      // Modern Floating Action Button for adding address
      floatingActionButton: !widget.isSelectionMode
          ? FloatingActionButton.extended(
        onPressed: () =>
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AddAddressScreen())),
        backgroundColor: const Color(0xFFFF8A00),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Add New",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      )
          : null,

      bottomNavigationBar: widget.isSelectionMode
          ? _selectionBottomButton()
          : null,

      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
          final defaultAddressId = userData?['defaultAddressId'];

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .collection('addresses')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());

              final addresses = snapshot.data!.docs;
              if (defaultAddressId != null) {
                addresses.sort((a, b) {
                  if (a.id == defaultAddressId) return -1;
                  if (b.id == defaultAddressId) return 1;
                  return 0;
                });
              }

              if (addresses.isEmpty) return _emptyState();

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                physics: const BouncingScrollPhysics(),
                itemCount: addresses.length,
                itemBuilder: (context, index) {
                  final address = addresses[index];
                  return _modernAddressCard(
                    address,
                    address.id,
                    address.id == defaultAddressId,
                    selectedAddressId == address.id,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.map_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text(
            "No saved addresses",
            style: TextStyle(fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black54),
          ),
          const Text("Add an address for faster checkout",
              style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _modernAddressCard(QueryDocumentSnapshot address, String addressId,
      bool isDefault, bool isSelected) {
    return GestureDetector(
      onTap: widget.isSelectionMode
          ? () => setState(() => selectedAddressId = addressId)
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDefault
                ? const Color(0xFFFF8A00)
                : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Modern Rounded Icon Container
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F2F2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _getLabelIcon(address['label']),
                    color: isDefault
                        ? const Color(0xFFFF8A00)
                        : Colors.black87,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        address['label'],
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      if (isDefault)
                        const Text(
                          "Default Address",
                          style: TextStyle(fontSize: 12,
                              color: Colors.green,
                              fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
                if (widget.isSelectionMode)
                  Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_off_rounded,
                    color: const Color(0xFFFF8A00),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                "${address['houseNo']}, ${address['area']}\n${address['city']} - ${address['pincode']}",
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                  height: 1.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            if (!widget.isSelectionMode) ...[
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _textActionButton(
                      "Edit", Icons.edit_outlined, Colors.blue, () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) =>
                        AddAddressScreen(
                          addressId: addressId,
                          addressData: address.data() as Map<String, dynamic>,
                        )));
                  }),
                  const SizedBox(width: 16),
                  if (!isDefault)
                    _textActionButton("Make Default", Icons.star_border_rounded,
                        Colors.black87, () => _setDefaultAddress(addressId)),
                  const SizedBox(width: 16),
                  _textActionButton("Delete", Icons.delete_outline_rounded,
                      Colors.redAccent, () => _deleteAddress(addressId)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _textActionButton(String label, IconData icon, Color color,
      VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(
                color: color, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _selectionBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5))
        ],
      ),
      child: SizedBox(
        height: 55,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF8A00),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
          onPressed: selectedAddressId == null
              ? null
              : () async {
            final selectedDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .collection('addresses')
                .doc(selectedAddressId)
                .get();

            Navigator.pop(
              context,
              {
                "id": selectedDoc.id,
                ...selectedDoc.data()!,
              },
            );
          },
          child: const Text("Deliver to this Address", style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
        ),
      ),
    );
  }

  // Logic remains same (Set Default & Delete)
  Future<void> _setDefaultAddress(String addressId) async {
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      "defaultAddressId": addressId,
    }, SetOptions(merge: true));
  }

  Future<void> _deleteAddress(String addressId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24)),
            title: const Text("Delete Address?"),
            content: const Text(
                "This will remove the address from your saved list."),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false),
                  child: const Text("Keep it")),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text(
                      "Delete", style: TextStyle(color: Colors.red))
              ),
            ],
          ),
    );

    if (confirm != true) return;
    final userRef = FirebaseFirestore.instance.collection('users').doc(
        user.uid);
    final addressRef = userRef.collection('addresses');
    final userDoc = await userRef.get();
    final currentDefaultId = userDoc.data()?['defaultAddressId'];

    await addressRef.doc(addressId).delete();

    if (currentDefaultId == addressId) {
      final remaining = await addressRef
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (remaining.docs.isNotEmpty) {
        await userRef.update({"defaultAddressId": remaining.docs.first.id});
      } else {
        await userRef.update({"defaultAddressId": null});
      }
    }
  }
}