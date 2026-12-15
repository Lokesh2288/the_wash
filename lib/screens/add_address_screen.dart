import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:the_wash/services/location_helper.dart';
import 'package:the_wash/services/service_area_checker.dart';
import 'map_address_picker.dart';

class AddAddressScreen extends StatefulWidget {
  final String? addressId;
  final Map<String, dynamic>? addressData;
  final bool isDefaultAddress;
  final VoidCallback? onAddressSaved;

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;

  const AddAddressScreen({
    super.key,
    this.addressId,
    this.addressData,
    this.onAddressSaved,
    this.isDefaultAddress = true,
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
  });

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  static const Color _accentColor = Color(0xFFFF5E00);
  static const Color _accentLightColor = Color(0xFFFF5E00);
  static const Color _textPrimary = Color(0xFF1F2937);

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
      isDefault = widget.isDefaultAddress;
    } else {
      isDefault = widget.isDefaultAddress;

      // Populate coordinates selected from the map.
      if (widget.initialLatitude != null &&
          widget.initialLongitude != null) {
        selectedLatLng = LatLng(
          widget.initialLatitude!,
          widget.initialLongitude!,
        );

        areaController.text = widget.initialAddress ?? '';

        _populateInitialLocationDetails();
      }
    }
  }

  @override
  void dispose() {
    houseController.dispose();
    areaController.dispose();
    cityController.dispose();
    stateController.dispose();
    pincodeController.dispose();
    landmarkController.dispose();
    super.dispose();
  }

  Future<bool> _isServiceableLocation() async {
    if (selectedLatLng == null) return false;

    return ServiceAreaChecker.isCoordinatesSupported(
      latitude: selectedLatLng!.latitude,
      longitude: selectedLatLng!.longitude,
    );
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
      selectedLatLng = LatLng(
        widget.addressData!['lat'],
        widget.addressData!['lng'],
      );
    }
  }

  Future<void> getCurrentLocation() async {
    if (loadingLocation) return;

    setState(() => loadingLocation = true);

    try {
      // 1. Check whether device location services are enabled.
      final bool serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!mounted) return;

        setState(() => loadingLocation = false);

        _showError(
          "Please enable your device location to use your current location.",
        );
        return;
      }

      // 2. Check location permission.
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (!mounted) return;

      if (permission == LocationPermission.denied) {
        setState(() => loadingLocation = false);

        _showError(
          "Location permission is required to get your current location.",
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() => loadingLocation = false);

        _showError(
          "Location permission is permanently denied. Please enable it from app settings.",
        );

        await Geolocator.openAppSettings();
        return;
      }

      // 3. Get current device coordinates.
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      // 4. Reverse geocode the selected coordinates.
      final List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isEmpty) {
        if (!mounted) return;

        setState(() => loadingLocation = false);
        _showError(
            "Unable to identify your current address. Please try again.");
        return;
      }

      final Placemark place = placemarks.first;

      if (!mounted) return;

      // 5. Update selected coordinates and address fields.
      setState(() {
        selectedLatLng = LatLng(
          position.latitude,
          position.longitude,
        );

        areaController.text = [
          place.street,
          place.subLocality,
        ].where((value) =>
        value != null && value
            .trim()
            .isNotEmpty)
            .map((value) => value!.trim())
            .toSet()
            .join(", ");

        cityController.text =
            place.locality ?? place.subAdministrativeArea ?? "";

        stateController.text = place.administrativeArea ?? "";

        pincodeController.text = place.postalCode ?? "";

        loadingLocation = false;
      });
    } catch (e) {
      debugPrint("Get current location error: $e");

      if (!mounted) return;

      setState(() => loadingLocation = false);

      _showError("Failed to get your current location. Please try again.");
    }
  }

  Future<void> _populateInitialLocationDetails() async {
    try {
      if (selectedLatLng == null) return;

      final placemarks = await placemarkFromCoordinates(
        selectedLatLng!.latitude,
        selectedLatLng!.longitude,
      );

      if (!mounted || placemarks.isEmpty) return;

      final place = placemarks.first;

      setState(() {
        if (areaController.text
            .trim()
            .isEmpty) {
          areaController.text = [
            place.street,
            place.subLocality,
          ]
              .where((value) =>
          value != null && value
              .trim()
              .isNotEmpty)
              .map((value) => value!.trim())
              .toSet()
              .join(', ');
        }

        cityController.text =
            place.locality ?? place.subAdministrativeArea ?? '';

        stateController.text =
            place.administrativeArea ?? '';

        pincodeController.text =
            place.postalCode ?? '';
      });
    } catch (error, stackTrace) {
      debugPrint('Initial address geocoding error: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> openMapPicker() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MapAddressPicker()),
    );
    if (result != null && result is Map<String, dynamic>) {
      selectedLatLng = LatLng(result["lat"], result["lng"]);
      List<Placemark> placemarks = await placemarkFromCoordinates(
        result["lat"],
        result["lng"],
      );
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

    if (selectedLatLng == null) {
      _showError(
        'Please select your location using GPS or the map.',
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => isLoading = true);

    /// CHECK SERVICE AREA
    final isSupported = await _isServiceableLocation();

    if (!isSupported) {
      setState(() => isLoading = false);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) {
          return Dialog(
            backgroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: Colors.grey.shade300, width: 1.2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.grey.shade300,
                        width: 1.2,
                      ),
                    ),
                    child: const Icon(
                      Icons.location_off_outlined,
                      color: _accentColor,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    "Service Not Available",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Sorry! We are currently not serving in ${cityController
                        .text.trim()}.\n\nPlease select a different location.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accentColor,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "UNDERSTOOD",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          letterSpacing: 0.4,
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
      await addressRef.doc(widget.addressId).update(addressData);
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

    setState(() => isLoading = false);

    if (widget.onAddressSaved != null) {
      widget.onAddressSaved!();
      return;
    }

    Navigator.pop(context, true);
  }

  void _showError(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.addressId == null ? "Add New Address" : "Update Address",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: _textPrimary,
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
      bottomNavigationBar: _buildBottomButton(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              _buildLocationPickerSection(),
              const SizedBox(height: 22),
              Text(
                "Save address as",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 10),
              _labelSelector(),
              const SizedBox(height: 22),
              Text(
                "Address details",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 10),
              _buildFormCard(),
              const SizedBox(height: 16),
              _buildDefaultSwitch(),
              const SizedBox(height: 28),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300, width: 1.2),
      ),
      child: Column(
        children: [
          _locationOptionTile(
            icon: Icons.my_location_rounded,
            title: "Use current location",
            subtitle: "Auto-detect using GPS",
            isAccentIcon: true,
            onTap: () async {
              final enabled = await LocationHelper.checkLocationEnabled(
                  context);
              if (!enabled) return;
              getCurrentLocation();
            },
            isLoading: loadingLocation,
          ),
          Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: Colors.grey.shade200,
          ),
          _locationOptionTile(
            icon: Icons.map_outlined,
            title: "Select on map",
            subtitle: "Pinpoint exact doorstep location",
            isAccentIcon: false,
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
    bool isAccentIcon = false,
    bool isLoading = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isAccentIcon
                      ? _accentColor.withOpacity(0.08)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: isAccentIcon
                        ? _accentColor.withOpacity(0.35)
                        : Colors.grey.shade300,
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: isLoading
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _accentColor,
                  ),
                )
                    : Icon(
                  icon,
                  color: isAccentIcon ? _accentColor : _textPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14.5,
                        color: isAccentIcon ? _accentColor : _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: isAccentIcon ? _accentColor : Colors.grey.shade500,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _labelSelector() {
    final List labels = [
      {"name": "Home", "icon": Icons.home_outlined},
      {"name": "Office", "icon": Icons.business_outlined},
      {"name": "Other", "icon": Icons.location_on_outlined},
    ];

    return Row(
      children: List.generate(labels.length, (index) {
        final label = labels[index];
        final bool isSelected = selectedLabel == label['name'];

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index < labels.length - 1 ? 10 : 0),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => setState(() => selectedLabel = label['name']),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _accentColor.withOpacity(0.07)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? _accentColor : Colors.grey.shade300,
                      width: isSelected ? 1.5 : 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        label['icon'],
                        color: isSelected ? _accentColor : Colors.grey.shade700,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label['name'],
                        style: TextStyle(
                          color: isSelected ? _accentColor : _textPrimary,
                          fontWeight:
                          isSelected ? FontWeight.w500 : FontWeight.w500,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300, width: 1.2),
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
              const SizedBox(width: 10),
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: readOnly,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: _textPrimary,
        ),
        validator: required
            ? (value) =>
        value == null || value
            .trim()
            .isEmpty ? validatorMsg : null
            : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 13.5,
          ),
          floatingLabelStyle: const TextStyle(
            color: _accentColor,
            fontWeight: FontWeight.w500,
          ),
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.grey.shade400,
            fontSize: 13.5,
          ),
          prefixIcon: Icon(
            icon,
            color: Colors.grey.shade600,
            size: 20,
          ),
          filled: true,
          fillColor: readOnly ? const Color(0xFFF9FAFB) : Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _accentColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultSwitch() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300, width: 1.2),
      ),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: isDefault,
        activeColor: Colors.white,
        activeTrackColor: _accentColor,
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: Colors.grey.shade300,
        onChanged: (val) => setState(() => isDefault = val),
        title: const Text(
          "Set as default address",
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14.5,
            color: _textPrimary,
          ),
        ),
        subtitle: Text(
          "Use this address automatically for future bookings",
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
            gradient: isLoading
                ? null
                : const LinearGradient(
              colors: [_accentLightColor, _accentColor],
            ),
            color: isLoading ? Colors.grey.shade300 : null,
            borderRadius: BorderRadius.circular(30),
          ),
          child: ElevatedButton(
            onPressed: isLoading ? null : saveAddress,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: isLoading
                ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : Text(
              widget.addressId == null
                  ? "Save Address"
                  : "Update Address",
              style: const TextStyle(
                fontSize: 15.5,
                color: Colors.white,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}