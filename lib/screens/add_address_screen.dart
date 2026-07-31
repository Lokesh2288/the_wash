import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:the_wash/services/location_helper.dart';
import 'map_address_picker.dart';

class AddAddressScreen extends StatefulWidget {
  final String? addressId;
  final Map<String, dynamic>? addressData;

  const AddAddressScreen({
    super.key,
    this.addressId,
    this.addressData,
  });

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController houseController = TextEditingController();
  final TextEditingController areaController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController pincodeController = TextEditingController();
  final TextEditingController landmarkController = TextEditingController();

  String selectedLabel = "Home";
  bool loadingLocation = false;
  bool isDefault = true;
  bool isLoading = false;
  LatLng? selectedLatLng;

  @override
  void initState() {
    super.initState();
    if (widget.addressData != null) {
      _populateData();
    } else {
      Future.microtask(() async {
        final enabled =
        await LocationHelper
            .checkLocationEnabled(context);

        if (!enabled) return;

        getCurrentLocation();
      });
    }
  }

  Future<bool> _isServiceableLocation() async {
    try {
      final city =
      cityController.text.trim().toLowerCase();

      final services = await FirebaseFirestore.instance
          .collection("services")
          .get();

      final Set<String> serviceAreas = {};

      for (final doc in services.docs) {
        final data = doc.data();

        final areas =
        List<String>.from(
          data["serviceArea"] ?? [],
        );

        for (final area in areas) {
          serviceAreas.add(
            area.trim().toLowerCase(),
          );
        }
      }

      return serviceAreas.contains(city);
    } catch (e) {
      debugPrint(
        "Service area check error: $e",
      );

      return false;
    }
  }

  void _populateData() {
    houseController.text = widget.addressData!['houseNo'] ?? "";
    areaController.text = widget.addressData!['area'] ?? "";
    cityController.text = widget.addressData!['city'] ?? "";
    stateController.text = widget.addressData!['state'] ?? "";
    pincodeController.text = widget.addressData!['pincode'] ?? "";
    landmarkController.text = widget.addressData!['landmark'] ?? "";
    selectedLabel = widget.addressData!['label'] ?? "Home";
    if (widget.addressData!['lat'] != null) {
      selectedLatLng =
          LatLng(widget.addressData!['lat'], widget.addressData!['lng']);
    }
  }

  Future<void> getCurrentLocation() async {
    setState(() => loadingLocation = true);
    try {
      bool serviceEnabled =
      await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => loadingLocation = false);
        if (!mounted) return;
        await LocationHelper.checkLocationEnabled(
          context,
        );
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        setState(() => loadingLocation = false);
        return;
      }
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      selectedLatLng = LatLng(position.latitude, position.longitude);
      List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude, position.longitude);
      Placemark place = placemarks.first;
      setState(() {
        areaController.text = place.street ?? "";
        cityController.text = place.locality ?? "";
        stateController.text = place.administrativeArea ?? "";
        pincodeController.text = place.postalCode ?? "";
        loadingLocation = false;
      });
    } catch (e) {
      setState(() => loadingLocation = false);
      _showError("Failed to get location");
    }
  }

  Future<void> openMapPicker() async {
    final result = await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const MapAddressPicker()));
    if (result != null && result is Map<String, dynamic>) {
      selectedLatLng = LatLng(result["lat"], result["lng"]);
      List<Placemark> placemarks = await placemarkFromCoordinates(
          result["lat"], result["lng"]);
      Placemark place = placemarks.first;
      setState(() {
        areaController.text = place.street ?? result["address"] ?? "";
        cityController.text = place.locality ?? "";
        stateController.text = place.administrativeArea ?? "";
        pincodeController.text = place.postalCode ?? "";
      });
    }
  }

  Future<void> saveAddress() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => isLoading = true);

    /// CHECK SERVICE AREA
    final isSupported = await _isServiceableLocation();

    if (!isSupported) {
      setState(() => isLoading = false);

      if (!mounted) return;

      // Modernized validation popup block
      showDialog(
        context: context,
        builder: (_) {
          return Dialog(
            backgroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF8A00).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.location_off_rounded,
                      color: Color(0xFFFF8A00),
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Service Not Available",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Sorry! We are currently not serving in ${cityController
                        .text.trim()}.\n\nPlease select a different location.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF8A00),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        "UNDERSTOOD",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      return;
    }

    final addressRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('addresses');

    final addressData = {
      "label": selectedLabel,
      "houseNo": houseController.text.trim(),
      "area": areaController.text.trim(),
      "city": cityController.text.trim(),
      "state": stateController.text.trim(),
      "pincode": pincodeController.text.trim(),
      "landmark": landmarkController.text.trim(),
      "lat": selectedLatLng?.latitude,
      "lng": selectedLatLng?.longitude,
      "updatedAt": FieldValue.serverTimestamp(),
    };

    String? newId;

    if (widget.addressId == null) {
      final doc = await addressRef.add({
        ...addressData,
        "createdAt": FieldValue.serverTimestamp(),
      });

      newId = doc.id;
    } else {
      await addressRef
          .doc(widget.addressId)
          .update(addressData);

      newId = widget.addressId;
    }

    if (isDefault && newId != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
        {
          "defaultAddressId": newId,
        },
        SetOptions(merge: true),
      );
    }

    setState(() => isLoading = false);

    if (!mounted) return;

    Navigator.pop(context, true);
  }

  void _showError(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
              Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.addressId == null ? "Add New Address" : "Update Address",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,),
        ),
      ),
      bottomNavigationBar: _buildBottomButton(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              _buildLocationPickerSection(),
              const SizedBox(height: 24),
              const Text("ADDRESS TYPE",
                  style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      letterSpacing: 1.2)),
              const SizedBox(height: 12),
              _labelSelector(),
              const SizedBox(height: 32),
              const Text("ADDRESS DETAILS",
                  style: TextStyle(fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      letterSpacing: 1.2)),
              const SizedBox(height: 12),
              _buildFormCard(),
              const SizedBox(height: 20),
              _buildDefaultSwitch(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationPickerSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          _locationOptionTile(
            icon: Icons.my_location_rounded,
            title: "Use Current Location",
            subtitle: "Auto-detect your location",
            onTap: () async {
              final enabled =
              await LocationHelper
                  .checkLocationEnabled(context);

              if (!enabled) return;

              getCurrentLocation();
            },
            isLoading: loadingLocation,
          ),
          const Divider(height: 1, indent: 60),
          _locationOptionTile(
            icon: Icons.map_outlined,
            title: "Select on Map",
            subtitle: "Pinpoint your exact location",
            onTap: openMapPicker,
          ),
        ],
      ),
    );
  }

  Widget _locationOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isLoading = false
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: const Color(0xFFFF8A00).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12)),
        child: isLoading
            ? const SizedBox(width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Color(0xFFFF8A00)))
            : Icon(icon, color: const Color(0xFFFF8A00), size: 24),
      ),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      subtitle: Text(
          subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        children: [
          _modernField(
            controller: houseController,
            label: "House / Flat / Floor No",
            hint: "Enter house or flat number",
            icon: Icons.home_outlined,
            validatorMsg: "This field is required",
          ),
          _modernField(
            controller: areaController,
            label: "Area / Street / Sector",
            hint: "Enter street or area",
            icon: Icons.location_on_outlined,
            validatorMsg: "This field is required",
          ),
          Row(
            children: [
              Expanded(
                child: _modernField(
                  controller: cityController,
                  label: "City",
                  hint: "Enter city",
                  icon: Icons.location_city_outlined,
                  validatorMsg: "Required",
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _modernField(
                  controller: pincodeController,
                  label: "Pincode",
                  hint: "Enter pincode",
                  icon: Icons.pin_outlined,
                  keyboardType: TextInputType.number,
                  validatorMsg: "Required",
                ),
              ),
            ],
          ),
          _modernField(
            controller: stateController,
            label: "State",
            hint: "Enter state",
            icon: Icons.map_outlined,
            validatorMsg: "Required",
          ),
          _modernField(
            controller: landmarkController,
            label: "Landmark (Optional)",
            hint: "Nearby landmark",
            icon: Icons.place_outlined,
            required: false,
          ),
        ],
      ),
    );
  }

  Widget _modernField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    String? validatorMsg,
    TextInputType keyboardType = TextInputType.text,
    bool required = true,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: readOnly,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
        validator: required
            ? (value) =>
        value == null || value.isEmpty ? validatorMsg : null
            : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(
            icon,
            color: const Color(0xFFFF8A00),
            size: 22,
          ),
          filled: true,
          fillColor:
          readOnly ? const Color(0xFFFAFAFA) : Colors.white,

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Colors.grey[100]!,
              width: 1,
            ),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: Color(0xFFFF8A00),
              width: 1,
            ),
          ),

          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: Colors.redAccent,
            ),
          ),

          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: Colors.redAccent,
              width: 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _labelSelector() {
    final List<Map<String, dynamic>> labels = [
      {"name": "Home", "icon": Icons.home_rounded},
      {"name": "Office", "icon": Icons.work_rounded},
      {"name": "Other", "icon": Icons.location_on_rounded},
    ];

    return Row(
      children: labels.map((label) {
        final bool isSelected = selectedLabel == label['name'];
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => selectedLabel = label['name']),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFFF8A00) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: isSelected ? const Color(0xFFFF8A00) : Colors
                        .grey[300]!),
                boxShadow: isSelected ? [
                  BoxShadow(color: const Color(0xFFFF8A00).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4))
                ] : [],
              ),
              child: Column(
                children: [
                  Icon(label['icon'],
                      color: isSelected ? Colors.white : Colors.grey[600],
                      size: 24),
                  const SizedBox(height: 4),
                  Text(label['name'],
                      style: TextStyle(color: isSelected ? Colors.white : Colors
                          .grey[700],
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDefaultSwitch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: isDefault,
        activeColor: const Color(0xFFFF8A00),
        onChanged: (val) => setState(() => isDefault = val),
        title: const Text("Set as Default Address",
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        subtitle: const Text(
            "Use this for future orders", style: TextStyle(fontSize: 12)),
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
      color: Colors.white,
      child: ElevatedButton(
        onPressed: isLoading ? null : saveAddress,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          elevation: 5,
          shadowColor: const Color(0xFFFF8A00).withOpacity(0.4),
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFFFF8A00), Color(0xFFFF5E00)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            height: 56,
            alignment: Alignment.center,
            child: isLoading
                ? const SizedBox(height: 24,
                width: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
                : Text(
              widget.addressId == null ? "SAVE ADDRESS" : "UPDATE ADDRESS",
              style: const TextStyle(fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}