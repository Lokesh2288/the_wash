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
  static const Color _accentColor = Color(0xFFFF5E00);
  static const Color _accentLightColor = Color(0xFFFF8A00);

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

  IconData _getLabelIcon(String label) {
    final lowerLabel = label.toLowerCase();
    if (lowerLabel.contains('home')) return Icons.home_outlined;
    if (lowerLabel.contains('work') || lowerLabel.contains('office')) {
      return Icons.business_outlined;
    }
    return Icons.location_on_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: Color(0xFF1F2937),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isSelectionMode
              ? "Select Service address"
              : "Saved addresses",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1F2937),
            letterSpacing: -0.3,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.shade300,
          ),
        ),
      ),
      floatingActionButton: !widget.isSelectionMode
          ? FloatingActionButton.extended(
        onPressed: () =>
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddAddressScreen()),
            ),
        backgroundColor: _accentColor,
        elevation: 2,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          "Add New",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      )
          : null,
      bottomNavigationBar:
      widget.isSelectionMode ? _selectionBottomButton() : null,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _accentColor),
            );
          }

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
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: _accentColor),
                );
              }

              final addresses = snapshot.data!.docs.toList();
              if (defaultAddressId != null) {
                addresses.sort((a, b) {
                  if (a.id == defaultAddressId) return -1;
                  if (b.id == defaultAddressId) return 1;
                  return 0;
                });
              }

              if (addresses.isEmpty) return _emptyState();

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                physics: const BouncingScrollPhysics(),
                itemCount: addresses.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade300, width: 1.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _accentColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _accentColor.withOpacity(0.45),
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.map_outlined,
                  size: 42,
                  color: _accentColor,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "No saved addresses",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Add an address for faster checkout",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modernAddressCard(QueryDocumentSnapshot address,
      String addressId,
      bool isDefault,
      bool isSelected,) {
    final data = address.data() as Map<String, dynamic>;
    final String label = (data['label'] ?? 'Address').toString().trim();
    final String name = (data['name'] ?? '').toString().trim();
    final String phone = (data['phone'] ?? '').toString().trim();
    final String titleText = name.isNotEmpty ? name : label;

    final String addressLine = [
      data['houseNo'],
      data['area'],
      data['city'],
      data['pincode'],
    ]
        .where((e) =>
    e != null && e
        .toString()
        .trim()
        .isNotEmpty)
        .join(", ");

    final bool highlighted =
    widget.isSelectionMode ? isSelected : isDefault;
    final String badgeText = isDefault
        ? "Default"
        : (isSelected && widget.isSelectionMode ? "Selected" : label);

    return Container(
      decoration: BoxDecoration(
        color: highlighted ? _accentColor.withOpacity(0.03) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted ? _accentColor : Colors.grey.shade300,
          width: highlighted ? 1.5 : 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.isSelectionMode
              ? () => setState(() => selectedAddressId = addressId)
              : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    /// LEFT ICON + STATUS/LABEL BADGE BOX
                    Container(
                      width: 68,
                      decoration: BoxDecoration(
                        color: highlighted
                            ? _accentColor.withOpacity(0.08)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: highlighted
                              ? _accentColor.withOpacity(0.55)
                              : Colors.grey.shade300,
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            child: Icon(
                              _getLabelIcon(label),
                              size: 24,
                              color:
                              highlighted ? _accentColor : Colors.black87,
                            ),
                          ),
                          if (badgeText.isNotEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 4,
                              ),
                              decoration: BoxDecoration(
                                color: highlighted
                                    ? _accentColor.withOpacity(0.14)
                                    : Colors.white,
                                border: Border(
                                  top: BorderSide(
                                    color: highlighted
                                        ? _accentColor.withOpacity(0.35)
                                        : Colors.grey.shade300,
                                    width: 1,
                                  ),
                                ),
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(11),
                                ),
                              ),
                              child: Text(
                                badgeText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: highlighted
                                      ? _accentColor
                                      : Colors.grey.shade700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 12),

                    /// ADDRESS DETAILS
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  titleText.isEmpty ? "Address" : titleText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1F2937),
                                  ),
                                ),
                              ),
                              if (widget.isSelectionMode)
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: isSelected
                                      ? _accentColor
                                      : Colors.grey.shade400,
                                  size: 22,
                                ),
                            ],
                          ),
                          if (name.isNotEmpty &&
                              label.isNotEmpty &&
                              name.toLowerCase() != label.toLowerCase()) ...[
                            const SizedBox(height: 2),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _accentColor,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            addressLine.isEmpty
                                ? "No address details provided"
                                : addressLine,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade700,
                              height: 1.35,
                            ),
                          ),
                          if (phone.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.phone_outlined,
                                  size: 14,
                                  color: Colors.grey.shade700,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  phone,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1F2937),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (!widget.isSelectionMode) ...[
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _textActionButton(
                        "Edit",
                        Icons.edit_outlined,
                        Colors.blue.shade700,
                            () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AddAddressScreen(
                                    addressId: addressId,
                                    addressData: data,
                                  ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      if (!isDefault)
                        _textActionButton(
                          "Make Default",
                          Icons.star_border_rounded,
                          _accentColor,
                              () => _setDefaultAddress(addressId),
                        ),
                      if (!isDefault) const SizedBox(width: 12),
                      _textActionButton(
                        "Delete",
                        Icons.delete_outline_rounded,
                        Colors.red.shade600,
                            () => _deleteAddress(addressId),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _textActionButton(String label,
      IconData icon,
      Color color,
      VoidCallback onTap,) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _selectionBottomButton() {
    final bool canConfirm = selectedAddressId != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade300, width: 1.2),
        ),
      ),
      child: SizedBox(
        height: 52,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: canConfirm
                ? const LinearGradient(
              colors: [_accentLightColor, _accentColor],
            )
                : null,
            color: canConfirm ? null : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: canConfirm ? _accentColor : Colors.grey.shade300,
              width: 1.2,
            ),
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: !canConfirm
                ? null
                : () async {
              final selectedDoc = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('addresses')
                  .doc(selectedAddressId)
                  .get();

              if (!mounted) return;
              Navigator.pop(
                context,
                {
                  "id": selectedDoc.id,
                  ...?selectedDoc.data(),
                },
              );
            },
            child: Text(
              "Your service will be provided to this Address",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: canConfirm ? Colors.white : Colors.grey.shade500,
              ),
            ),
          ),
        ),
      ),
    );
  }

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
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: Colors.grey.shade300, width: 1.2),
            ),
            title: const Text(
              "Delete Address?",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            content: const Text(
              "This will remove the address from your saved list.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  "Keep it",
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Delete",
                  style: TextStyle(
                      color: Colors.red, fontWeight: FontWeight.w600),
                ),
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