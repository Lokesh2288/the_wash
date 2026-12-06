import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Replace with your Google Places API key or pass via --dart-define=GOOGLE_PLACES_API_KEY=...
const String kGooglePlacesApiKey = String.fromEnvironment(
  'GOOGLE_PLACES_API_KEY',
  defaultValue: 'AIzaSyCXX6yEB5DySEYUkL3CXjwGTicgO7hB0sY',
);

class MapAddressPicker extends StatefulWidget {
  const MapAddressPicker({super.key});

  @override
  State<MapAddressPicker> createState() => _MapAddressPickerState();
}

class _MapAddressPickerState extends State<MapAddressPicker> {
  static const Color _accentColor = Color(0xFFFF5E00);
  static const Color _accentLightColor = Color(0xFFFF8A00);
  static const Color _textPrimary = Color(0xFF1F2937);
  static const String _recentPrefsKey = 'recent_service_locations_v1';

  GoogleMapController? mapController;
  LatLng selectedLocation = const LatLng(24.0754, 75.0764);

  String primaryLocationTitle = "Searching location...";
  String secondaryLocationSubtitle = "";
  String fullAddress = "Searching for address...";
  String currentGpsSubtitle = "Detecting your current location...";

  bool isMoving = false;
  bool isFetchingAddress = false;
  bool isLocatingCurrent = false;
  List recentLocations = [];

  final TextEditingController mapSearchController = TextEditingController();
  final TextEditingController sheetSearchController = TextEditingController();

  final String _mapStyle = '''[
    {"featureType": "poi","stylers": [{"visibility": "off"}]},
    {"featureType": "transit","stylers": [{"visibility": "off"}]},
    {"featureType": "road","elementType": "labels.icon","stylers": [{"visibility": "off"}]}
  ]''';

  @override
  void initState() {
    super.initState();
    _loadRecentLocations();
    _resolveAddress(selectedLocation);
    _detectCurrentLocation(moveCamera: false);
  }

  @override
  void dispose() {
    mapSearchController.dispose();
    sheetSearchController.dispose();
    mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadRecentLocations() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_recentPrefsKey) ?? [];
    final parsed = [];
    for (final item in rawList) {
      try {
        final decoded = jsonDecode(item);
        if (decoded is Map<String, dynamic>) {
          parsed.add(decoded);
        }
      } catch (_) {

      }
    }
    if (mounted) {
      setState(() => recentLocations = parsed);
    }
  }

  Future<void> _saveRecentLocation({
    required String title,
    required String subtitle,
    required double lat,
    required double lng,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final entry = {
      'title': title,
      'subtitle': subtitle,
      'lat': lat,
      'lng': lng,
    };

    final updated = [
      entry,
      ...recentLocations.where(
            (e) => !(e['title'] == title && e['subtitle'] == subtitle),
      ),
    ].take(8).toList();

    await prefs.setStringList(
      _recentPrefsKey,
      updated.map((e) => jsonEncode(e)).toList(),
    );

    if (mounted) {
      setState(() => recentLocations = updated);
    }
  }

  Future<void> _resolveAddress(LatLng position) async {
    setState(() => isFetchingAddress = true);
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final titleCandidate = [
          place.subLocality,
          place.thoroughfare,
          place.name,
        ]
            .where((e) =>
        e != null && e
            .trim()
            .isNotEmpty)
            .cast<String>()
            .toList();

        final subtitleCandidate = [
          place.locality,
          place.subAdministrativeArea,
          place.administrativeArea,
          place.postalCode,
          place.country,
        ]
            .where((e) =>
        e != null && e
            .trim()
            .isNotEmpty)
            .cast<String>()
            .toList();

        final title = titleCandidate.isNotEmpty
            ? titleCandidate.first
            : (place.locality ?? "Selected Location");
        final subtitle = subtitleCandidate.join(", ");
        final combined = [
          place.name ?? place.street,
          place.locality,
          place.administrativeArea,
          place.postalCode,
        ]
            .where((e) =>
        e != null && e
            .toString()
            .trim()
            .isNotEmpty)
            .join(", ");

        if (mounted) {
          setState(() {
            primaryLocationTitle = title;
            secondaryLocationSubtitle = subtitle;
            fullAddress = combined.isNotEmpty ? combined : title;
            isFetchingAddress = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          primaryLocationTitle = "Location pin dropped";
          secondaryLocationSubtitle =
          "${position.latitude.toStringAsFixed(4)}, ${position.longitude
              .toStringAsFixed(4)}";
          fullAddress = secondaryLocationSubtitle;
          isFetchingAddress = false;
        });
      }
    }
  }

  Future<void> _detectCurrentLocation({bool moveCamera = true}) async {
    setState(() => isLocatingCurrent = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            isLocatingCurrent = false;
            currentGpsSubtitle = "Location services are turned off";
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            isLocatingCurrent = false;
            currentGpsSubtitle = "Location permission required";
          });
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final target = LatLng(pos.latitude, pos.longitude);
      final placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      String gpsLine =
          "${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(
          4)}";
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = [
          p.subLocality,
          p.locality,
          p.subAdministrativeArea,
          p.administrativeArea,
          p.postalCode,
          p.country,
        ].where((e) =>
        e != null && e
            .trim()
            .isNotEmpty).join(", ");
        if (parts.isNotEmpty) gpsLine = parts;
      }

      if (mounted) {
        setState(() {
          currentGpsSubtitle = gpsLine;
          isLocatingCurrent = false;
          if (moveCamera) {
            selectedLocation = target;
          }
        });
      }

      if (moveCamera) {
        await mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(target, 17),
        );
        await _resolveAddress(target);
      }
    } catch (_) {
      if (mounted) {
        setState(() => isLocatingCurrent = false);
      }
    }
  }

  Future<void> _moveToPrediction({
    required String? latStr,
    required String? lngStr,
    required String? description,
  }) async {
    final lat = double.tryParse(latStr ?? '');
    final lng = double.tryParse(lngStr ?? '');
    if (lat == null || lng == null) return;

    final target = LatLng(lat, lng);
    setState(() => selectedLocation = target);
    await mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(target, 17),
    );
    await _resolveAddress(target);
    await _saveRecentLocation(
      title: primaryLocationTitle,
      subtitle: secondaryLocationSubtitle.isNotEmpty
          ? secondaryLocationSubtitle
          : (description ?? ''),
      lat: lat,
      lng: lng,
    );
  }

  Widget _buildPlacesAutocompleteField({
    required TextEditingController controller,
    required String hintText,
    required ValueChanged<String>? onChanged,
    required Future<void> Function(
        String? lat,
        String? lng,
        String? description,
        ) onPlaceSelected,
  }) {
    return GooglePlaceAutoCompleteTextField(
      textEditingController: controller,
      googleAPIKey: kGooglePlacesApiKey,
      debounceTime: 400,
      countries: const ["in"],
      isLatLngRequired: true,
      boxDecoration: const BoxDecoration(),
      seperatedBuilder: Divider(
        height: 1,
        thickness: 1,
        color: Colors.grey.shade200,
      ),
      containerHorizontalPadding: 0,
      containerVerticalPadding: 0,
      inputDecoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: Colors.grey.shade500,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: Colors.grey.shade600,
          size: 22,
        ),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
          onPressed: () {
            controller.clear();
            onChanged?.call('');
          },
          icon: Icon(
            Icons.close_rounded,
            size: 18,
            color: Colors.grey.shade500,
          ),
        )
            : null,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
      ),
      itemBuilder: (context, index, prediction) {
        final mainText =
            prediction.structuredFormatting?.mainText ??
                prediction.description ??
                '';
        final secondaryText =
            prediction.structuredFormatting?.secondaryText ?? '';

        return Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.location_on_outlined,
                  size: 19,
                  color: _accentColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mainText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                      ),
                    ),
                    if (secondaryText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        secondaryText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
      getPlaceDetailWithLatLng: (prediction) async {
        await onPlaceSelected(
          prediction.lat,
          prediction.lng,
          prediction.description,
        );
      },
      itemClick: (prediction) {
        final desc = prediction.description ?? '';
        controller.text = desc;
        controller.selection = TextSelection.fromPosition(
          TextPosition(offset: desc.length),
        );
        onChanged?.call(desc);
      },
    );
  }

  void _openChangeLocationSheet() {
    sheetSearchController.clear();
    String sheetQuery = "";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filteredRecents = recentLocations.where((item) {
              if (sheetQuery.isEmpty) return true;
              final combined =
              "${item['title'] ?? ''} ${item['subtitle'] ?? ''}"
                  .toLowerCase();
              return combined.contains(sheetQuery);
            }).toList();

            return Container(
              height: MediaQuery
                  .of(context)
                  .size
                  .height * 0.86,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(
                  top: BorderSide(color: Colors.grey.shade300, width: 1.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  /// TITLE + CLOSE ICON
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "Change service location",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 24,
                            color: _textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// AUTOCOMPLETE SEARCH INPUT IN SHEET
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.grey.shade300,
                          width: 1.2,
                        ),
                      ),
                      child: _buildPlacesAutocompleteField(
                        controller: sheetSearchController,
                        hintText: "Search for area, street, landmark...",
                        onChanged: (val) {
                          setSheetState(() {
                            sheetQuery = val.trim().toLowerCase();
                          });
                        },
                        onPlaceSelected: (lat, lng, desc) async {
                          if (context.mounted) Navigator.pop(context);
                          mapSearchController.text = desc ?? '';
                          await _moveToPrediction(
                            latStr: lat,
                            lngStr: lng,
                            description: desc,
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        2,
                        20,
                        MediaQuery
                            .of(context)
                            .padding
                            .bottom + 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          /// USE CURRENT LOCATION TILE
                          Container(
                            decoration: BoxDecoration(
                              color: _accentColor.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _accentColor.withOpacity(0.45),
                                width: 1.2,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () async {
                                  Navigator.pop(context);
                                  await _detectCurrentLocation(
                                      moveCamera: true);
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 13,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.my_location_rounded,
                                        size: 20,
                                        color: _accentColor,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              "Use current location",
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: _accentColor,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              currentGpsSubtitle,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: Colors.grey.shade700,
                                                height: 1.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 22,
                                        color: _accentColor,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          Text(
                            "Recently searched locations",
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700,
                            ),
                          ),

                          const SizedBox(height: 12),

                          if (filteredRecents.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 24,
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                  width: 1.2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  "No recently searched locations yet",
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredRecents.length,
                              separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = filteredRecents[index];
                                final title =
                                (item['title'] ?? 'Location').toString();
                                final subtitle =
                                (item['subtitle'] ?? '').toString();
                                final lat =
                                (item['lat'] as num?)?.toDouble();
                                final lng =
                                (item['lng'] as num?)?.toDouble();

                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () async {
                                        Navigator.pop(context);
                                        if (lat != null && lng != null) {
                                          final target = LatLng(lat, lng);
                                          setState(
                                                () => selectedLocation = target,
                                          );
                                          await mapController?.animateCamera(
                                            CameraUpdate.newLatLngZoom(
                                              target,
                                              17,
                                            ),
                                          );
                                          await _resolveAddress(target);
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(14),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF3F4F6),
                                                borderRadius:
                                                BorderRadius.circular(11),
                                                border: Border.all(
                                                  color: Colors.grey.shade300,
                                                  width: 1,
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.location_on_outlined,
                                                size: 20,
                                                color: _accentColor,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    title,
                                                    maxLines: 1,
                                                    overflow:
                                                    TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                      FontWeight.w700,
                                                      color: _textPrimary,
                                                    ),
                                                  ),
                                                  if (subtitle.isNotEmpty) ...[
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      subtitle,
                                                      maxLines: 2,
                                                      overflow:
                                                      TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12.5,
                                                        color:
                                                        Colors.grey.shade600,
                                                        height: 1.35,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool canConfirm = !isFetchingAddress && !isMoving;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [

          /// TOP HEADER BAR ("<- Select service location")
          SafeArea(
            bottom: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: _textPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    "Select service location",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: Colors.grey.shade300),

          /// MAP + FLOATING AUTOCOMPLETE SEARCH + PIN + USE CURRENT LOCATION PILL
          Expanded(
            child: Stack(
              children: [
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
                    _resolveAddress(selectedLocation);
                  },
                ),

                /// DARK TOOLTIP + CENTER PIN MARKER
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _textPrimary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "Your service will be provided here",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              "Move pin to your exact service spot",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        margin: EdgeInsets.only(bottom: isMoving ? 14 : 0),
                        child: const Icon(
                          Icons.location_on_rounded,
                          size: 44,
                          color: _accentColor,
                        ),
                      ),
                      Container(
                        width: 10,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.25),
                          borderRadius: const BorderRadius.all(
                            Radius.elliptical(10, 4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 62),
                    ],
                  ),
                ),

                /// FLOATING "Use current location" PILL BUTTON
                Positioned(
                  bottom: 14,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        onTap: isLocatingCurrent
                            ? null
                            : () => _detectCurrentLocation(moveCamera: true),
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: _accentColor.withOpacity(0.55),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isLocatingCurrent)
                                const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _accentColor,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.my_location_rounded,
                                  size: 16,
                                  color: _accentColor,
                                ),
                              const SizedBox(width: 8),
                              const Text(
                                "Use current location",
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _accentColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                /// FLOATING AUTOCOMPLETE SEARCH BAR ON TOP OF MAP
                Positioned(
                  top: 14,
                  left: 16,
                  right: 16,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.grey.shade300,
                        width: 1.2,
                      ),
                    ),
                    child: _buildPlacesAutocompleteField(
                      controller: mapSearchController,
                      hintText: "Search for a new area, locality...",
                      onChanged: (_) => setState(() {}),
                      onPlaceSelected: (lat, lng, desc) async {
                        FocusScope.of(context).unfocus();
                        await _moveToPrediction(
                          latStr: lat,
                          lngStr: lng,
                          description: desc,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// BOTTOM SHEET PANEL ("Service location" + Card + Confirm CTA)
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery
                  .of(context)
                  .padding
                  .bottom + 18,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border(
                top: BorderSide(color: Colors.grey.shade300, width: 1.2),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Service location",
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 10),

                /// SELECTED LOCATION CARD WITH "Change" BUTTON
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.grey.shade300,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 24,
                        color: _accentColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: isFetchingAddress
                            ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: LinearProgressIndicator(
                            minHeight: 3,
                            color: _accentColor,
                            backgroundColor: Color(0xFFF3F4F6),
                          ),
                        )
                            : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              primaryLocationTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: _textPrimary,
                              ),
                            ),
                            if (secondaryLocationSubtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                secondaryLocationSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _openChangeLocationSheet,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _accentColor,
                          side: BorderSide(
                            color: _accentColor.withOpacity(0.55),
                            width: 1.2,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          "Change",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                /// PRIMARY CONFIRM BUTTON ("Confirm Location >")
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: canConfirm
                          ? const LinearGradient(
                        colors: [_accentLightColor, _accentColor],
                      )
                          : null,
                      color: canConfirm ? null : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(30),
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
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: !canConfirm
                          ? null
                          : () async {
                        await _saveRecentLocation(
                          title: primaryLocationTitle,
                          subtitle: secondaryLocationSubtitle.isNotEmpty
                              ? secondaryLocationSubtitle
                              : fullAddress,
                          lat: selectedLocation.latitude,
                          lng: selectedLocation.longitude,
                        );
                        if (!mounted) return;
                        Navigator.pop(context, {
                          "lat": selectedLocation.latitude,
                          "lng": selectedLocation.longitude,
                          "address": fullAddress,
                        });
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Confirm Location",
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: canConfirm
                                  ? Colors.white
                                  : Colors.grey.shade500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 22,
                            color: canConfirm
                                ? Colors.white
                                : Colors.grey.shade500,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}