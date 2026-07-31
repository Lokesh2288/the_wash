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

  // Premium Uber-style minimal map configuration
  final String _mapStyle = '''[
    {"featureType": "poi","stylers": [{"visibility": "off"}]},
    {"featureType": "transit","stylers": [{"visibility": "off"}]},
    {"featureType": "road","elementType": "labels.icon","stylers": [{"visibility": "off"}]}
  ]''';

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
      backgroundColor: Colors.white,
      body: Stack(
        children: [

          /// GOOGLE MAP WITH PREMIUM MINIMAL THEME
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: selectedLocation,
              zoom: 16,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            style: _mapStyle,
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

          /// CUSTOM CENTER PIN (Animated Elastic Float)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: EdgeInsets.only(bottom: isMoving ? 18 : 0),
                  child: const Icon(
                    Icons.location_on_rounded,
                    size: 44,
                    color: Color(0xFF111827), // Crisp charcoal minimal pin
                  ),
                ),
                Container(
                  width: 8,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.25),
                    borderRadius: const BorderRadius.all(
                        Radius.elliptical(8, 4)),
                  ),
                ),
                const SizedBox(height: 44), // Alignment correction offset
              ],
            ),
          ),

          /// FLOATING TOP SEARCH HEADER (Uber/Tracking Page style)
          _buildFloatingSearchHeader(),

          /// EXPANDABLE DRAGGABLE ADDRESS SHEET
          _buildDraggableAddressSheet(),
        ],
      ),
    );
  }

  Widget _buildFloatingSearchHeader() {
    return Positioned(
      top: 54,
      left: 16,
      right: 16,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2))
                ],
              ),
              child: const Icon(
                  Icons.arrow_back, size: 20, color: Color(0xFF111827)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, 4))
                ],
              ),
              child: GooglePlaceAutoCompleteTextField(
                textEditingController: searchController,
                googleAPIKey: "AIzaSyCXX6yEB5DySEYUkL3CXjwGTicgO7hB0sY",
                debounceTime: 400,
                countries: const ["in"],
                isLatLngRequired: true,
                inputDecoration: const InputDecoration(
                  hintText: "Search for locality, building, street...",
                  hintStyle: TextStyle(color: Color(0xFF9CA3AF),
                      fontSize: 14,
                      fontWeight: FontWeight.w400),
                  prefixIcon: Icon(
                      Icons.search_rounded, color: Color(0xFF111827), size: 22),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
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
    );
  }

  Widget _buildDraggableAddressSheet() {
    return DraggableScrollableSheet(
      initialChildSize: 0.32,
      minChildSize: 0.32,
      maxChildSize: 0.60,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black12, blurRadius: 20, offset: Offset(0, -2))
            ],
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            physics: const ClampingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Color(0xFF111827),
                          size: 18),
                      const SizedBox(width: 8),
                      Text(
                        "Confirm Service Address".toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B7280),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (isFetchingAddress) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.0),
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: Color(0xFF111827),
                        backgroundColor: Color(0xFFF3F4F6),
                      ),
                    ),
                  ] else
                    ...[
                      Text(
                        address,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111827),
                          height: 1.4,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],

                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF111827),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      onPressed: isFetchingAddress || isMoving
                          ? null
                          : () {
                        Navigator.pop(context, {
                          "lat": selectedLocation.latitude,
                          "lng": selectedLocation.longitude,
                          "address": address,
                        });
                      },
                      child: const Text(
                        "Confirm Location",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}