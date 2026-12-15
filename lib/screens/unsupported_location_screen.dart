import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'package:the_wash/screens/map_address_picker.dart';

class UnsupportedLocationScreen extends StatefulWidget {
  final Future<void> Function() onRetry;

  /// Returns true if a saved default address exists.
  final Future<bool> Function()? onCheckSavedLocation;

  /// Called when the user selects a location from the map.
  final Future<void> Function(
      double latitude,
      double longitude,
      String address,
      )? onLocationSelected;

  final void Function(Object error, StackTrace stackTrace)? onRetryError;

  final String? currentAreaLabel;

  const UnsupportedLocationScreen({
    super.key,
    required this.onRetry,
    this.onCheckSavedLocation,
    this.onLocationSelected,
    this.onRetryError,
    this.currentAreaLabel,
  });

  @override
  State<UnsupportedLocationScreen> createState() =>
      _UnsupportedLocationScreenState();
}

class _UnsupportedLocationScreenState extends State<UnsupportedLocationScreen>
    with WidgetsBindingObserver {
  static const Color _darkOrange = Color(0xFFFF5E00);
  static const Color _orangeTint = Color(0xFFFFF2EA);
  static const Color _actionGrey = Color(0xFF424242);
  static const Color _textPrimary = Color(0xFF1A1A1A);
  static const Color _textSecondary = Color(0xFF5A5A5A);
  static const Color _pageBg = Color(0xFFF4F5F7);
  static const Color _cardBg = Colors.white;
  static const Color _divider = Color(0xFFECEEF2);

  bool _isLoading = false;
  bool _isChecking = true;

  bool _hasSavedDefaultLocation = false;

  bool _isLocationDisabled = false;
  bool _isPermissionDenied = false;
  bool _isPermissionPermanentlyDenied = false;

  bool _awaitingSettingsReturn = false;
  bool _hasHandledSettingsReturn = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _initializeLocationFlow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // --------------------------------------------------
  // APP LIFECYCLE
  // --------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _awaitingSettingsReturn &&
        !_hasHandledSettingsReturn) {
      _awaitingSettingsReturn = false;
      _hasHandledSettingsReturn = true;

      _onReturnedFromSettings();
    }
  }

  // --------------------------------------------------
  // STEP 1: INITIAL LOCATION CHECK
  // --------------------------------------------------

  Future<void> _initializeLocationFlow() async {
    if (!mounted) return;

    setState(() {
      _isChecking = true;
    });

    try {
      bool hasSaved = false;

      // First check saved default address.
      if (widget.onCheckSavedLocation != null) {
        hasSaved = await widget.onCheckSavedLocation!();
      }

      if (!mounted) return;

      setState(() {
        _hasSavedDefaultLocation = hasSaved;
      });

      await _refreshDeviceLocationFlags();

      if (!mounted) return;

      // If a saved address exists, let the parent validate it.
      // This does not require GPS permission.
      if (_hasSavedDefaultLocation) {
        await _runLocationCheck();
        return;
      }

      // No saved address: check GPS automatically if access
      // is already available.
      final accessReady = !_isLocationDisabled &&
          !_isPermissionDenied &&
          !_isPermissionPermanentlyDenied;

      if (accessReady) {
        await _runLocationCheck();
      }
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // DEVICE LOCATION STATUS
  // --------------------------------------------------

  Future<void> _refreshDeviceLocationFlags() async {
    final serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!mounted) return;

    if (!serviceEnabled) {
      setState(() {
        _isLocationDisabled = true;
        _isPermissionDenied = false;
        _isPermissionPermanentlyDenied = false;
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
    });
  }

  // --------------------------------------------------
  // RUN PARENT LOCATION VALIDATION
  // --------------------------------------------------

  Future<void> _runLocationCheck() async {
    if (_isLoading || !mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await widget.onRetry();
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);

      if (mounted) {
        _showMessage(
          "Unable to check your location. Please try again.",
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // RECHECK SAVED ADDRESS AND DEVICE STATUS
  // --------------------------------------------------

  Future<void> _recheckStatusOnly() async {
    if (_isLoading || _isChecking) return;

    setState(() {
      _isChecking = true;
    });

    try {
      if (widget.onCheckSavedLocation != null) {
        _hasSavedDefaultLocation =
        await widget.onCheckSavedLocation!();
      }

      await _refreshDeviceLocationFlags();
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // RETURN FROM SETTINGS
  // --------------------------------------------------

  Future<void> _onReturnedFromSettings() async {
    await _recheckStatusOnly();

    if (!mounted) return;

    final accessReady = !_isLocationDisabled &&
        !_isPermissionDenied &&
        !_isPermissionPermanentlyDenied;

    if (accessReady) {
      await _runLocationCheck();
    }
  }

  // --------------------------------------------------
  // LOCATION PERMISSION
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
        "Location permission is required to check your current location.",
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
  // OPEN LOCATION SETTINGS
  // --------------------------------------------------

  Future<void> _openLocationSettingsOnce() async {
    if (_isLoading) return;

    _awaitingSettingsReturn = true;
    _hasHandledSettingsReturn = false;

    try {
      await Geolocator.openLocationSettings();
    } catch (error, stackTrace) {
      _awaitingSettingsReturn = false;

      widget.onRetryError?.call(error, stackTrace);

      _showMessage(
        "Unable to open location settings. Please enable GPS manually.",
      );
    }
  }

  // --------------------------------------------------
  // OPEN APP SETTINGS
  // --------------------------------------------------

  Future<void> _openAppSettingsOnce() async {
    if (_isLoading) return;

    _awaitingSettingsReturn = true;
    _hasHandledSettingsReturn = false;

    try {
      await Geolocator.openAppSettings();
    } catch (error, stackTrace) {
      _awaitingSettingsReturn = false;

      widget.onRetryError?.call(error, stackTrace);

      _showMessage("Unable to open app settings.");
    }
  }

  // --------------------------------------------------
  // CHECK CURRENT DEVICE LOCATION
  // --------------------------------------------------

  Future<void> _checkCurrentLocationOnce() async {
    if (_isLoading || _isChecking) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!mounted) return;

      if (!serviceEnabled) {
        setState(() {
          _isLocationDisabled = true;
        });

        await _openLocationSettingsOnce();
        return;
      }

      final granted = await _requestLocationPermission();

      if (!granted) {
        if (_isPermissionPermanentlyDenied) {
          await _openAppSettingsOnce();
        }

        return;
      }

      setState(() {
        _isLocationDisabled = false;
      });

      await widget.onRetry();
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);

      _showMessage(
        "Couldn't check your current location. Please try again.",
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        await _refreshDeviceLocationFlags();
      }
    }
  }

  // --------------------------------------------------
  // SELECT LOCATION FROM MAP
  // --------------------------------------------------

  Future<void> _openMapPicker() async {
    if (_isLoading || _isChecking) return;

    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => const MapAddressPicker(),
      ),
    );

    if (!mounted || result == null) return;

    if (result is! Map) {
      _showMessage(
        "Invalid location selected. Please try again.",
      );
      return;
    }

    final latitude =
    (result['lat'] as num?)?.toDouble();

    final longitude =
    (result['lng'] as num?)?.toDouble();

    final address =
    (result['address'] ?? '').toString();

    if (latitude == null || longitude == null) {
      _showMessage(
        "Unable to get selected location coordinates.",
      );
      return;
    }

    if (latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      _showMessage(
        "Invalid location coordinates. Please select again.",
      );
      return;
    }

    if (widget.onLocationSelected == null) {
      _showMessage(
        "Unable to process the selected location.",
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Pass actual selected map coordinates to parent.
      await widget.onLocationSelected!(
        latitude,
        longitude,
        address,
      );
    } catch (error, stackTrace) {
      widget.onRetryError?.call(error, stackTrace);

      if (mounted) {
        _showMessage(
          "Unable to update selected location.",
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // SNACKBAR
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
  // DYNAMIC COPY & ILLUSTRATION
  // --------------------------------------------------

  bool get _needsLocationAccess =>
      _isLocationDisabled ||
          _isPermissionDenied ||
          _isPermissionPermanentlyDenied;

  bool get _shouldAskCurrentLocation =>
      !_hasSavedDefaultLocation && _needsLocationAccess;

  String get _illustrationAsset {
    if (_shouldAskCurrentLocation) {
      return 'assets/images/enable_location_service.png';
    }

    return 'assets/images/service_not_available.png';
  }

  String get _headline {
    if (_isChecking) {
      return "Checking saved location";
    }

    if (_shouldAskCurrentLocation) {
      return _isLocationDisabled
          ? "No saved location found"
          : "Check your current location";
    }

    return "Service unavailable here";
  }

  String get _subtitle {
    if (_isChecking) {
      return "Checking if you have a saved default address...";
    }

    if (_shouldAskCurrentLocation) {
      if (_isLocationDisabled) {
        return "No saved default location was found. Turn on location services to check your current location.";
      }

      if (_isPermissionPermanentlyDenied) {
        return "No saved default location was found. Enable location permission in App Settings to check your current location.";
      }

      return "No saved default location was found. Allow location access to check your current location.";
    }

    if (_hasSavedDefaultLocation) {
      return "Your saved default location isn't in our service zone yet. Select another location to continue.";
    }

    return "This location isn't supported yet. Select another location on the map to continue.";
  }

  IconData get _statusIcon {
    if (_shouldAskCurrentLocation) {
      return _isLocationDisabled
          ? Icons.location_disabled_rounded
          : Icons.my_location_rounded;
    }

    return Icons.fmd_bad_outlined;
  }

  String get _primaryCtaLabel {
    if (_shouldAskCurrentLocation) {
      if (_isLocationDisabled) {
        return "Enable Location & Check";
      }

      if (_isPermissionPermanentlyDenied) {
        return "Open App Settings";
      }

      return "Check Current Location";
    }

    return "Select Another Location";
  }

  Future<void> _handlePrimaryCta() async {
    if (_shouldAskCurrentLocation) {
      if (_isLocationDisabled) {
        await _openLocationSettingsOnce();
      } else if (_isPermissionPermanentlyDenied) {
        await _openAppSettingsOnce();
      } else {
        await _checkCurrentLocationOnce();
      }
    } else {
      await _openMapPicker();
    }
  }

  // --------------------------------------------------
  // UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final hasArea =
        widget.currentAreaLabel
            ?.trim()
            .isNotEmpty == true;

    final locationTag = hasArea
        ? widget.currentAreaLabel!.trim()
        : (_hasSavedDefaultLocation
        ? "Saved default location"
        : "No saved default location");

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _cardBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          "Select Location",
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w500,
            color: _textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // MAIN STATUS CARD
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  color: _orangeTint,
                                  borderRadius:
                                  BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _statusIcon,
                                  size: 22,
                                  color: _darkOrange,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _headline,
                                      style: const TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w500,
                                        color: _textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _subtitle,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        height: 1.45,
                                        color: _textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(
                            height: 1,
                            color: _divider,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(
                                Icons.bookmark_border_rounded,
                                size: 17,
                                color: _actionGrey,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  locationTag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: _actionGrey,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed:
                                (_isLoading || _isChecking)
                                    ? null
                                    : _recheckStatusOnly,
                                style: TextButton.styleFrom(
                                  foregroundColor: _darkOrange,
                                  padding:
                                  const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                  MaterialTapTargetSize
                                      .shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(30),
                                  ),
                                ),
                                icon: _isChecking
                                    ? const SizedBox(
                                  height: 14,
                                  width: 14,
                                  child:
                                  CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _darkOrange,
                                  ),
                                )
                                    : const Icon(
                                  Icons.refresh_rounded,
                                  size: 16,
                                  color: _darkOrange,
                                ),
                                label: const Text(
                                  "Recheck",
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: _darkOrange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ALTERNATIVE OPTION CARD
                    Material(
                      color: _cardBg,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: (_isLoading || _isChecking)
                            ? null
                            : (_shouldAskCurrentLocation
                            ? _openMapPicker
                            : _checkCurrentLocationOnce),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius:
                            BorderRadius.circular(14),
                            border: Border.all(color: _divider),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _shouldAskCurrentLocation
                                    ? Icons.map_outlined
                                    : Icons.my_location_rounded,
                                size: 20,
                                color: _darkOrange,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _shouldAskCurrentLocation
                                          ? "Choose Another Location on Map"
                                          : "Check Current Location Instead",
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w500,
                                        color: _textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _shouldAskCurrentLocation
                                          ? "Pick an address manually"
                                          : "Detect your current GPS location",
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: _textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: _actionGrey,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // CENTRAL LOCATION ILLUSTRATION
                    const SizedBox(height: 20),

                    Center(
                      child: Image.asset(
                        _illustrationAsset,
                        height: 170,
                        width: 190,
                        fit: BoxFit.contain,
                        errorBuilder: (context,
                            error,
                            stackTrace,) {
                          return const SizedBox(
                            height: 170,
                            width: 190,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // BOTTOM ACTION BAR
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: _cardBg,
                border: Border(
                  top: BorderSide(color: _divider),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_isLoading || _isChecking)
                      ? null
                      : _handlePrimaryCta,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _darkOrange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                    _darkOrange.withValues(alpha: 0.4),
                    disabledForegroundColor: Colors.white70,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                      : Text(
                    _primaryCtaLabel,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}