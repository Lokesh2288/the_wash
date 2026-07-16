import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

class AgentLiveMap extends StatefulWidget {
  final String agentId;
  final double userLat;
  final double userLng;

  const AgentLiveMap({
    super.key,
    required this.agentId,
    required this.userLat,
    required this.userLng,
  });

  @override
  State<AgentLiveMap> createState() => _AgentLiveMapState();
}

class _AgentLiveMapState extends State<AgentLiveMap> {
  GoogleMapController? mapController;

  Set<Marker> markers = {};
  Set<Polyline> polylines = {};

  final PolylinePoints polylinePoints = PolylinePoints();

  static const String googleApiKey = "AIzaSyCXX6yEB5DySEYUkL3CXjwGTicgO7hB0sY";

  LatLng? previousPosition;
  BitmapDescriptor? bikeIcon;

  String etaText = "";
  Timer? debounce;

  bool isCameraFitted = false;

  @override
  void initState() {
    super.initState();
    _loadBikeIcon();
  }

  Future<void> _loadBikeIcon() async {
    bikeIcon = await BitmapDescriptor.fromAssetImage(
      const ImageConfiguration(size: Size(48, 48)),
      'assets/pointer.png',
    );
    if (mounted) setState(() {});
  }

  double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    return double.tryParse(value.toString()) ?? 0.0;
  }

  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _buildMap(),
        _buildETABox(),
      ],
    );
  }

  Widget _buildMap() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('agents')
          .doc(widget.agentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;

        final agentLat = toDouble(data['currentLocation']?['lat']);
        final agentLng = toDouble(data['currentLocation']?['lng']);

        if (agentLat == 0.0 || agentLng == 0.0) {
          return const Center(child: Text("Waiting for agent..."));
        }

        final agentPos = LatLng(agentLat, agentLng);
        final userPos = LatLng(widget.userLat, widget.userLng);

        /// ✅ Safe post-frame update
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleMapUpdate(agentPos, userPos);
        });

        return GoogleMap(
          initialCameraPosition: CameraPosition(
            target: agentPos,
            zoom: 14,
          ),
          markers: markers,
          polylines: polylines,
          zoomControlsEnabled: false,
          onMapCreated: (c) => mapController = c,
        );
      },
    );
  }

  Widget _buildETABox() {
    return Positioned(
      top: 20,
      right: 20,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          etaText.isEmpty ? "Calculating..." : etaText,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  void _handleMapUpdate(LatLng agentPos, LatLng userPos) {
    final rotation = _calculateBearing(previousPosition, agentPos);
    previousPosition = agentPos;

    /// ✅ Update markers WITH UI refresh
    setState(() {
      markers = {
        Marker(
          markerId: const MarkerId("agent"),
          position: agentPos,
          rotation: rotation,
          anchor: const Offset(0.5, 0.5),
          icon: bikeIcon ?? BitmapDescriptor.defaultMarker,
        ),
        Marker(
          markerId: const MarkerId("user"),
          position: userPos,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueBlue,
          ),
        ),
      };
    });

    /// ✅ Fit camera only once
    if (!isCameraFitted) {
      _fitCamera(agentPos, userPos);
      isCameraFitted = true;
    }

    /// ✅ Debounced route
    _debouncedRoute(agentPos, userPos);
  }

  void _fitCamera(LatLng a, LatLng b) {
    if (mapController == null) return;

    LatLngBounds bounds = LatLngBounds(
      southwest: LatLng(
        min(a.latitude, b.latitude),
        min(a.longitude, b.longitude),
      ),
      northeast: LatLng(
        max(a.latitude, b.latitude),
        max(a.longitude, b.longitude),
      ),
    );

    mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 80),
    );
  }

  void _debouncedRoute(LatLng start, LatLng end) {
    debounce?.cancel();
    debounce = Timer(const Duration(seconds: 2), () {
      _updateRoute(start, end);
    });
  }

  Future<void> _updateRoute(LatLng start, LatLng end) async {
    final result = await polylinePoints.getRouteBetweenCoordinates(
      request: PolylineRequest(
        origin: PointLatLng(start.latitude, start.longitude),
        destination: PointLatLng(end.latitude, end.longitude),
        mode: TravelMode.driving,
      ),
      googleApiKey: googleApiKey,
    );

    if (result.points.isEmpty) return;

    final route = result.points
        .map((p) => LatLng(p.latitude, p.longitude))
        .toList();

    final distanceMeters = _calculateDistance(route);

    final speed = 30 * 1000 / 3600;
    final minutes = (distanceMeters / speed) / 60;

    if (!mounted) return;

    setState(() {
      etaText = "${minutes.toStringAsFixed(0)} min";
      polylines = {
        Polyline(
          polylineId: const PolylineId("route"),
          points: route,
          width: 5,
        ),
      };
    });
  }

  double _calculateBearing(LatLng? from, LatLng to) {
    if (from == null) return 0;

    double lat1 = from.latitude * pi / 180;
    double lon1 = from.longitude * pi / 180;

    double lat2 = to.latitude * pi / 180;
    double lon2 = to.longitude * pi / 180;

    double dLon = lon2 - lon1;

    double y = sin(dLon) * cos(lat2);
    double x =
        cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon);

    return (atan2(y, x) * 180 / pi + 360) % 360;
  }

  double _calculateDistance(List<LatLng> points) {
    double total = 0;
    for (int i = 0; i < points.length - 1; i++) {
      total += _distanceBetween(points[i], points[i + 1]);
    }
    return total;
  }

  double _distanceBetween(LatLng a, LatLng b) {
    const R = 6371000;

    final dLat = _degToRad(b.latitude - a.latitude);
    final dLng = _degToRad(b.longitude - a.longitude);

    final x =
        sin(dLat / 2) * sin(dLat / 2) +
            cos(_degToRad(a.latitude)) *
                cos(_degToRad(b.latitude)) *
                sin(dLng / 2) *
                sin(dLng / 2);

    final c = 2 * atan2(sqrt(x), sqrt(1 - x));

    return R * c;
  }

  double _degToRad(double d) => d * pi / 180;
}