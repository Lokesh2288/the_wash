import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geocoding/geocoding.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:url_launcher/url_launcher.dart';

class FullScreenTrackingPage extends StatefulWidget {
  final String agentId;
  final Map<String, dynamic>? agentData;
  final double userLat;
  final double userLng;
  final Map<String, dynamic>? bookingData;

  const FullScreenTrackingPage({
    super.key,
    required this.agentId,
    required this.userLat,
    required this.userLng,
    this.agentData,
    this.bookingData,
  });

  @override
  State<FullScreenTrackingPage> createState() => _FullScreenTrackingPageState();
}

class _FullScreenTrackingPageState extends State<FullScreenTrackingPage> {
  GoogleMapController? mapController;
  LatLng? agentPosition;
  LatLng? lastRouteFetchPosition;
  late LatLng userLocation;
  BitmapDescriptor? carIcon;
  BitmapDescriptor? userIcon;
  StreamSubscription? locationSub;
  Set<Polyline> polylines = {};
  DateTime? lastRouteTime;

  bool isArrived = false;

  String etaText = "Calculating...";
  String agentAddress = "Fetching location...";
  String userAddress = "";

  @override
  void initState() {
    super.initState();
    _setupInitialLocation();
    _loadIcons();
    listenAgentLocation();
  }

  void _setupInitialLocation() {
    final address = widget.bookingData?['address'];
    if (address != null && address['lat'] != null) {
      userLocation = LatLng((address['lat'] as num).toDouble(),
          (address['lng'] as num).toDouble());
      userAddress = "${address['label'] ?? 'Home'}\n${address['houseNo'] ??
          ''}, ${address['area'] ?? ''}";
    } else {
      userLocation = LatLng(widget.userLat, widget.userLng);
    }
  }

  Future<void> _loadIcons() async {
    carIcon = await BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(100, 100)), 'assets/pointer.png');
    userIcon = await BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(100, 100)),
        'assets/destination_pin.png');
  }

  void listenAgentLocation() {
    locationSub = FirebaseFirestore.instance
        .collection('agents')
        .doc(widget.agentId)
        .snapshots()
        .listen((doc) {
      if (!doc.exists) return;
      final data = doc.data();
      final loc = data?['currentLocation'];
      if (loc == null) return;

      final newPosition = LatLng(
          (loc['lat'] as num).toDouble(), (loc['lng'] as num).toDouble());

      if (agentPosition == null) {
        agentPosition = newPosition;
        _fitMap();
        _refreshData(newPosition);
      } else {
        _animateMarker(newPosition);
      }

      if (_shouldFetchRoute(newPosition)) {
        _refreshData(newPosition);
      }
    });
  }

  void _refreshData(LatLng pos) {
    // Calculate distance in meters
    final distanceToUser = _distance(pos, userLocation);

    if (distanceToUser <= 30) {
      setState(() {
        isArrived = true;
        etaText = "Arrived";
        polylines.clear(); // Remove the line when they arrive
      });
      _getAgentAddress(pos); // Optional: keep updating address name
      lastRouteFetchPosition = pos;
      lastRouteTime = DateTime.now();
    } else {
      setState(() {
        isArrived = false;
      });
      drawRoute(pos, userLocation);
      fetchETA(pos);
      _getAgentAddress(pos);
      lastRouteFetchPosition = pos;
      lastRouteTime = DateTime.now();
    }
  }

  void _fitMap() {
    if (mapController == null || agentPosition == null) return;
    mapController!.animateCamera(CameraUpdate.newLatLngBounds(
      LatLngBounds(
        southwest: LatLng(
            math.min(agentPosition!.latitude, userLocation.latitude),
            math.min(agentPosition!.longitude, userLocation.longitude)),
        northeast: LatLng(
            math.max(agentPosition!.latitude, userLocation.latitude),
            math.max(agentPosition!.longitude, userLocation.longitude)),
      ),
      100,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          _buildGoogleMap(),
          _buildFloatingHeader(),
          _buildDraggableSheet(),
        ],
      ),
    );
  }

  Widget _buildGoogleMap() {
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: userLocation, zoom: 15),
      onMapCreated: (c) => mapController = c,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      markers: {
        if (agentPosition != null)
          Marker(
            markerId: const MarkerId("agent"),
            position: agentPosition!,
            icon: carIcon ?? BitmapDescriptor.defaultMarker,
            anchor: const Offset(0.5, 0.5),
            flat: true,
          ),
        Marker(
          markerId: const MarkerId("user"),
          position: userLocation,
          icon: userIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        ),
      },
      polylines: polylines,
      style: _mapStyle,
    );
  }

  Widget _buildFloatingHeader() {
    return Positioned(
      top: 54,
      left: 16,
      right: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _floatingActionButton(Icons.arrow_back, () => Navigator.pop(context)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[900], // Minimalist dark theme for status cards
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                    Icons.delivery_dining, color: Color(0xFFFF8A00), size: 18),
                const SizedBox(width: 12),
                Text(
                  isArrived ? "Agent has Arrived" : "Arriving in $etaText",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    letterSpacing: -0.2,
                  ),
                )
              ],
            ),
          ),
          const SizedBox(width: 40), // Balanced Layout Spacer
        ],
      ),
    );
  }

  Widget _buildDraggableSheet() {
    return DraggableScrollableSheet(
      initialChildSize: 0.38,
      minChildSize: 0.38,
      maxChildSize: 0.85,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                _buildAgentInfoSection(),
                _buildOrderDetailsSection(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAgentInfoSection() {
    final data = widget.agentData;
    final int jobsDone = (data?['jobs'] ?? 0);
    final String rating = (data?['rating'] ?? 4.8).toString();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        children: [
          // Elegant Monochromatic profile layout
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.grey[100],
            backgroundImage: data?['photo'] != null ? NetworkImage(
                data!['photo']) : null,
            child: data?['photo'] == null ? Icon(
                Icons.person, size: 28, color: Colors.grey[600]) : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data?['name'] ?? "Your Professional",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(Icons.star_rounded, color: Colors.grey[900], size: 16),
                    const SizedBox(width: 2),
                    Text(
                      rating,
                      style: const TextStyle(fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Colors.black87),
                    ),
                    const SizedBox(width: 6),
                    Text("•", style: TextStyle(color: Colors.grey[400])),
                    const SizedBox(width: 6),
                    Text(
                      "$jobsDone Jobs Done",
                      style: TextStyle(color: Colors.grey[600],
                          fontSize: 13,
                          fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Clean, high-end action buttons inspired by Uber's minimalist system
          _actionIcon(
              Icons.chat_bubble_outline_rounded, "sms:${data?['phone'] ?? ''}"),
          const SizedBox(width: 12),
          _actionIcon(Icons.phone_outlined, "tel:${data?['phone'] ?? ''}"),
        ],
      ),
    );
  }

  Widget _buildOrderDetailsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: Colors.grey[100], thickness: 1, height: 1),
          const SizedBox(height: 20),

          if (isArrived) ...[
            // What to show when the agent is at the location
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.stars_rounded,
                    color: Colors.black87,
                    size: 32,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Ready to begin?",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Please meet the agent at your door to start the service.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),

                  // OPTIONAL: Add a Verification OTP box if your app uses one
                  /*
                const SizedBox(height: 16),
                Text(
                  "SHARE OTP: ${widget.bookingData?['otp'] ?? '1234'}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                */
                ],
              ),
            ),
          ] else
            ...[

              Text(
                "Agent Route".toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey[500],
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),

              // Uber-style precise vertical point-to-point step indicator
              _timelineStep(true, "Current Location", agentAddress),
              _timelineConnector(),
              _timelineStep(
                  false, "Destination", userAddress.replaceAll('\n', ', ')),
            ],

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _floatingActionButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))
          ],
        ),
        child: Icon(icon, size: 20, color: Colors.black87),
      ),
    );
  }

  Widget _actionIcon(IconData icon, String url) {
    return InkWell(
      onTap: () async => await launchUrl(Uri.parse(url)),
      borderRadius: BorderRadius.circular(100),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          // FIXED: Shifted .withOpacity outside the bracket so it applies to the Color, not the int
          color: Colors.grey[50]?.withOpacity(0.9) ?? Colors.grey[50],
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey[200]!, width: 1),
        ),
        child: Icon(icon, color: Colors.black87, size: 20),
      ),
    );
  }

  Widget _timelineStep(bool isOrigin, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3.0, left: 2.0),
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: isOrigin ? Colors.black87 : Colors.grey[400],
              // Changed from BoxShape.square to BoxShape.rectangle
              shape: isOrigin ? BoxShape.rectangle : BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.w500,
                    fontSize: 12,
                    color: Colors.grey[500]),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black87,
                    fontSize: 14,
                    fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _timelineConnector() {
    return Container(
      margin: const EdgeInsets.only(left: 6, top: 4, bottom: 4),
      height: 24,
      width: 1.5,
      color: Colors.grey[200],
    );
  }

  final String _mapStyle = '''[
    {"featureType": "poi","stylers": [{"visibility": "off"}]},
    {"featureType": "transit","stylers": [{"visibility": "off"}]},
    {"featureType": "road","elementType": "labels.icon","stylers": [{"visibility": "off"}]}
  ]''';

  bool _shouldFetchRoute(LatLng newPos) {
    if (lastRouteFetchPosition == null) return true;
    final moved = _distance(lastRouteFetchPosition!, newPos);
    return moved > 100;
  }

  double _distance(LatLng a, LatLng b) {
    const R = 6371000;
    final dLat = _rad(b.latitude - a.latitude);
    final dLng = _rad(b.longitude - a.longitude);
    final aa = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(a.latitude)) * math.cos(_rad(b.latitude)) *
            math.sin(dLng / 2) * math.sin(dLng / 2);
    return R * 2 * math.atan2(math.sqrt(aa), math.sqrt(1 - aa));
  }

  double _rad(double d) => d * math.pi / 180;

  void _animateMarker(LatLng newPos) {
    setState(() => agentPosition = newPos);
  }

  Future<void> fetchETA(LatLng pos) async {
    final url = "https://maps.googleapis.com/maps/api/directions/json?origin=${pos
        .latitude},${pos.longitude}&destination=${userLocation
        .latitude},${userLocation
        .longitude}&key=AIzaSyCXX6yEB5DySEYUkL3CXjwGTicgO7hB0sY";
    try {
      final response = await http.get(Uri.parse(url));
      final data = jsonDecode(response.body);
      if (data['routes'].isNotEmpty) {
        setState(() =>
        etaText = data['routes'][0]['legs'][0]['duration']['text']);
      }
    } catch (e) {}
  }

  Future<void> _getAgentAddress(LatLng pos) async {
    try {
      final placemarks = await placemarkFromCoordinates(
          pos.latitude, pos.longitude);
      if (placemarks.isNotEmpty) {
        setState(() =>
        agentAddress =
        "${placemarks.first.name}, ${placemarks.first.locality}");
      }
    } catch (e) {}
  }

  Future<void> drawRoute(LatLng start, LatLng end) async {
    PolylinePoints polylinePoints = PolylinePoints();
    final result = await polylinePoints.getRouteBetweenCoordinates(
      googleApiKey: "AIzaSyCXX6yEB5DySEYUkL3CXjwGTicgO7hB0sY",
      request: PolylineRequest(
        origin: PointLatLng(start.latitude, start.longitude),
        destination: PointLatLng(end.latitude, end.longitude),
        mode: TravelMode.driving,
      ),
    );
    if (result.points.isNotEmpty) {
      setState(() {
        polylines = {
          Polyline(
            polylineId: const PolylineId("route"),
            points: result.points
                .map((e) => LatLng(e.latitude, e.longitude))
                .toList(),
            width: 4,
            color: Colors.black87,
            // Changed route line to bold dark charcoal/black for premium minimal maps
            jointType: JointType.round,
          )
        };
      });
    }
  }
}