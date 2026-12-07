import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'package:the_wash/screens/map_address_picker.dart';

class UnsupportedLocationScreen extends StatefulWidget {
  final Future<void> Function() onRetry;

  final void Function(Object error, StackTrace stackTrace)? onRetryError;

  final String? currentAreaLabel;

  const UnsupportedLocationScreen({
    super.key,
    required this.onRetry,
    this.onRetryError,
    this.currentAreaLabel,
  });

  @override
  State<UnsupportedLocationScreen> createState() =>
      _UnsupportedLocationScreenState();
}

class _UnsupportedLocationScreenState extends State<UnsupportedLocationScreen>
    with WidgetsBindingObserver {

  static const Color _orange = Color(0xFFFF8A00);
  static const Color _orangeSoft = Color(0xFFFFF4E8);
  static const Color _dark = Color(0xFF1C1C1C);
  static const Color _grey = Color(0xFF696969);
  static const Color _border = Color(0xFFE8E8E8);
  static const Color _background = Color(0xFFF7F7F7);

  bool _isLoading = false;
  bool _isChecking = true;
  bool _isLocationDisabled = false;
  bool _isPermissionDenied = false;
  bool _isPermissionPermanentlyDenied = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _checkLocationStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Detect when user returns from device settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkLocationStatus();
    }
  }

  // --------------------------------------------------
  // LOCATION STATUS
  // --------------------------------------------------

  Future<void> _checkLocationStatus() async {
    if (!mounted) return;

    setState(() {
      _isChecking = true;
    });

    try {
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!mounted) return;

      if (!serviceEnabled) {
        setState(() {
          _isLocationDisabled = true;
          _isPermissionDenied = false;
          _isPermissionPermanentlyDenied = false;
          _isChecking = false;
        });

        return;
      }

      final permission = await Geolocator.checkPermission();

      if (!mounted) return;

      setState(() {
        _isLocationDisabled = false;

        _isPermissionDenied =
            permission == LocationPermission.denied;

        _isPermissionPermanentlyDenied =
            permission == LocationPermission.deniedForever;

        _isChecking = false;
      });
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);

      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // REQUEST LOCATION PERMISSION
  // --------------------------------------------------

  Future<bool> _requestLocationPermission() async {
    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (!mounted) return false;

    if (permission == LocationPermission.denied) {
      setState(() {
        _isPermissionDenied = true;
        _isPermissionPermanentlyDenied = false;
      });

      _showMessage(
        "Location permission is required to detect your current location.",
      );

      return false;
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _isPermissionDenied = false;
        _isPermissionPermanentlyDenied = true;
      });

      return false;
    }

    setState(() {
      _isPermissionDenied = false;
      _isPermissionPermanentlyDenied = false;
    });

    return true;
  }

  // --------------------------------------------------
  // ENABLE LOCATION SERVICES
  // --------------------------------------------------

  Future<void> _enableLocationServices() async {
    if (_isLoading) return;

    try {
      await Geolocator.openLocationSettings();
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);

      _showMessage(
        "Unable to open location settings. Please enable GPS manually.",
      );
    }
  }

  // --------------------------------------------------
  // OPEN APP SETTINGS
  // --------------------------------------------------

  Future<void> _openAppSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);

      _showMessage(
        "Unable to open app settings.",
      );
    }
  }

  // --------------------------------------------------
  // CURRENT LOCATION RETRY
  // --------------------------------------------------

  Future<void> _handleRetry() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // First check GPS.
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _isLocationDisabled = true;
          });
        }

        await _enableLocationServices();

        return;
      }

      // Then check permission.
      final permissionGranted =
      await _requestLocationPermission();

      if (!permissionGranted) {
        if (_isPermissionPermanentlyDenied) {
          await _openAppSettings();
        }

        return;
      }

      // Location access is available.
      await widget.onRetry();
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);

      _showMessage(
        "Couldn't refresh your location. Please try again.",
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        await _checkLocationStatus();
      }
    }
  }

  // --------------------------------------------------
  // MANUAL LOCATION SELECTION
  // --------------------------------------------------

  Future<void> _openMapPicker() async {
    if (_isLoading) return;

    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => const MapAddressPicker(),
      ),
    );

    if (result != null && mounted) {
      await _handleManualLocationSelection();
    }
  }

  Future<void> _handleManualLocationSelection() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await widget.onRetry();
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);

      _showMessage(
        "Unable to update selected location.",
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // MESSAGE
  // --------------------------------------------------

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // --------------------------------------------------
  // DYNAMIC CONTENT
  // --------------------------------------------------

  String get _title {
    if (_isChecking) {
      return "Checking location...";
    }

    if (_isLocationDisabled) {
      return "Enable Location Services";
    }

    if (_isPermissionPermanentlyDenied) {
      return "Location Permission Required";
    }

    if (_isPermissionDenied) {
      return "Allow Location Access";
    }

    return "We don't deliver here yet";
  }

  String get _description {
    if (_isChecking) {
      return "Please wait while we check your device location.";
    }

    if (_isLocationDisabled) {
      return "Your device location is turned off. Please enable GPS to discover nearby services and check availability.";
    }

    if (_isPermissionPermanentlyDenied) {
      return "Location permission is permanently denied. Please allow location access from your device app settings.";
    }

    if (_isPermissionDenied) {
      return "The Wash needs your location permission to find nearby services and check availability.";
    }

    return "Looks like this location is outside our current service area. Try another address or select your location on the map.";
  }

  IconData get _locationIcon {
    if (_isLocationDisabled) {
      return Icons.location_disabled_rounded;
    }

    if (_isPermissionDenied ||
        _isPermissionPermanentlyDenied) {
      return Icons.location_off_rounded;
    }

    return Icons.location_searching_rounded;
  }

  String get _primaryButtonText {
    if (_isLocationDisabled) {
      return "Enable Location Services";
    }

    if (_isPermissionPermanentlyDenied) {
      return "Open App Settings";
    }

    if (_isPermissionDenied) {
      return "Allow Location Access";
    }

    return "Change Location";
  }

  Future<void> _handlePrimaryAction() async {
    if (_isLocationDisabled) {
      await _enableLocationServices();
    } else if (_isPermissionPermanentlyDenied) {
      await _openAppSettings();
    } else if (_isPermissionDenied) {
      await _handleRetry();
    } else {
      await _openMapPicker();
    }
  }

  // --------------------------------------------------
  // UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final needsLocationAccess =
        _isLocationDisabled ||
            _isPermissionDenied ||
            _isPermissionPermanentlyDenied;

    return Scaffold(
      backgroundColor: Colors.white,

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),

          child: Column(
            children: [

              // LOCATION STATUS
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),

                decoration: BoxDecoration(
                  color: _background,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: _border),
                ),

                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    Icon(
                      _locationIcon,
                      size: 16,
                      color: _orange,
                    ),

                    const SizedBox(width: 7),

                    Flexible(
                      child: Text(
                        needsLocationAccess
                            ? "Location access required"
                            : (widget.currentAreaLabel
                            ?.trim()
                            .isNotEmpty == true
                            ? widget.currentAreaLabel!
                            : "Location not in service zone"),

                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,

                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _dark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // LOCATION ICON
              Stack(
                alignment: Alignment.center,
                children: [

                  Container(
                    height: 130,
                    width: 130,

                    decoration: const BoxDecoration(
                      color: _orangeSoft,
                      shape: BoxShape.circle,
                    ),
                  ),

                  Container(
                    height: 92,
                    width: 92,

                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _orange.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),

                    child: Icon(
                      _locationIcon,
                      size: 42,
                      color: _orange,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // TITLE
              Text(
                _title,

                textAlign: TextAlign.center,

                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: _dark,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 12),

              // DESCRIPTION
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                ),

                child: Text(
                  _description,

                  textAlign: TextAlign.center,

                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.6,
                    color: _grey,
                  ),
                ),
              ),

              const Spacer(),

              // PRIMARY BUTTON
              SizedBox(
                width: double.infinity,
                height: 52,

                child: ElevatedButton(
                  onPressed: (_isLoading || _isChecking)
                      ? null
                      : _handlePrimaryAction,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    disabledBackgroundColor:
                    _orange.withValues(alpha: 0.4),
                    elevation: 0,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),

                  child: _isLoading

                      ? const SizedBox(
                    height: 21,
                    width: 21,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.3,
                      color: Colors.white,
                    ),
                  )

                      : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [

                      Icon(
                        _isLocationDisabled
                            ? Icons.gps_fixed_rounded
                            : _isPermissionPermanentlyDenied
                            ? Icons.settings_rounded
                            : _isPermissionDenied
                            ? Icons.my_location_rounded
                            : Icons.map_outlined,

                        size: 20,
                        color: Colors.white,
                      ),

                      const SizedBox(width: 9),

                      Text(
                        _primaryButtonText,

                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // SECONDARY BUTTON
              SizedBox(
                width: double.infinity,
                height: 50,

                child: OutlinedButton(
                  onPressed: (_isLoading || _isChecking)
                      ? null
                      : needsLocationAccess
                      ? _openMapPicker
                      : _handleRetry,

                  style: OutlinedButton.styleFrom(
                    foregroundColor: _dark,
                    side: const BorderSide(
                      color: _border,
                    ),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [

                      Icon(
                        needsLocationAccess
                            ? Icons.map_outlined
                            : Icons.my_location_rounded,

                        size: 19,
                        color: _orange,
                      ),

                      const SizedBox(width: 8),

                      Text(
                        needsLocationAccess
                            ? "Choose Location Manually"
                            : "Use Current Location",

                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}