import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_places_flutter/google_places_flutter.dart';

class MapAddressPicker extends StatefulWidget {
  const MapAddressPicker({super.key});

  @override
  State<MapAddressPicker> createState() => _MapAddressPickerState();
}

class _MapAddressPickerState extends State<MapAddressPicker> {
  GoogleMapController? mapController;
  LatLng selectedLocation = const LatLng(24.0754, 75.0764);
  String address = "Searching for address...";
  bool isMoving = false;
  bool isFetchingAddress = false;

  final TextEditingController searchController = TextEditingController();

  Future<void> getAddress(LatLng position) async {
    setState(() => isFetchingAddress = true);
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        setState(() {
          address = "${place.name ?? place.street}, ${place.locality}, ${place
              .administrativeArea} ${place.postalCode}";
          isFetchingAddress = false;
        });
      }
    } catch (e) {
      setState(() {
        address = "Address not found";
        isFetchingAddress = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    getAddress(selectedLocation);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [

          /// GOOGLE MAP
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: selectedLocation,
              zoom: 16,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            // We'll use a custom modern button
            zoomControlsEnabled: false,
            onMapCreated: (controller) {
              mapController = controller;
            },
            onCameraMoveStarted: () {
              setState(() => isMoving = true);
            },
            onCameraMove: (position) {
              selectedLocation = position.target;
            },
            onCameraIdle: () {
              setState(() => isMoving = false);
              getAddress(selectedLocation);
            },
          ),

          /// CUSTOM CENTER PIN (Animated)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  // Change .bottom to .only(bottom: ...)
                  margin: EdgeInsets.only(bottom: isMoving ? 20 : 0),
                  child: Icon(
                    Icons.location_on_rounded,
                    size: 45,
                    color: isMoving ? const Color(0xFFFF8A00) : Colors
                        .redAccent,
                  ),
                ),
                // Small shadow under the pin
                Container(
                  width: 8,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.all(Radius.elliptical(8, 4)),
                  ),
                ),
                const SizedBox(height: 45), // Offset for pin point
              ],
            ),
          ),

          /// TOP OVERLAY & SEARCH
          _buildTopSearch(),

          /// ADDRESS SELECTION PANEL
          _buildAddressPanel(),
        ],
      ),
    );
  }

  Widget _buildTopSearch() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black.withOpacity(0.4), Colors.transparent],
          ),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
                child: const Icon(
                    Icons.arrow_back_ios_new, size: 20, color: Colors.black87),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Material(
                elevation: 8,
                shadowColor: Colors.black26,
                borderRadius: BorderRadius.circular(16),
                child: GooglePlaceAutoCompleteTextField(
                  textEditingController: searchController,
                  googleAPIKey: "AIzaSyCXX6yEB5DySEYUkL3CXjwGTicgO7hB0sY",
                  // Note: Redacted in response
                  debounceTime: 400,
                  countries: const ["in"],
                  isLatLngRequired: true,
                  inputDecoration: InputDecoration(
                    hintText: "Search for locality, area...",
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                    prefixIcon: const Icon(
                        Icons.search, color: Color(0xFFFF8A00)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  getPlaceDetailWithLatLng: (prediction) {
                    double lat = double.parse(prediction.lat!);
                    double lng = double.parse(prediction.lng!);
                    selectedLocation = LatLng(lat, lng);
                    mapController?.animateCamera(
                        CameraUpdate.newLatLng(selectedLocation));
                    getAddress(selectedLocation);
                  },
                  itemClick: (prediction) {
                    searchController.text = prediction.description!;
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressPanel() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, -5)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Icon(
                    Icons.location_on, color: Color(0xFFFF8A00), size: 20),
                const SizedBox(width: 8),
                Text(
                  "Confirm Selection",
                  style: TextStyle(fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                      letterSpacing: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 12),
            isFetchingAddress
                ? const LinearProgressIndicator(minHeight: 2,
                color: Color(0xFFFF8A00),
                backgroundColor: Color(0xFFF2F2F2))
                : Text(
              address,
              style: const TextStyle(fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                  height: 1.4),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8A00),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                onPressed: isFetchingAddress || isMoving ? null : () {
                  Navigator.pop(context, {
                    "lat": selectedLocation.latitude,
                    "lng": selectedLocation.longitude,
                    "address": address,
                  });
                },
                child: const Text(
                  "Confirm & Continue",
                  style: TextStyle(fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}