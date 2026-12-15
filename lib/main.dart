import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';

import 'core/localization/app_languages.dart';
import 'core/localization/language_provider.dart';
import 'generated/l10n/app_localizations.dart';

import 'core/services/maintenance_mode_controller.dart';
import 'core/services/app_update_controller.dart';

import 'services/internet_service.dart';
import 'services/notification_service.dart';
import 'services/service_area_checker.dart';

import 'screens/home_screen.dart';
import 'screens/app_loading_screen.dart';
import 'screens/login_screen.dart';
import 'screens/unsupported_location_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/add_address_screen.dart';

import '../widgets/update_required_screen.dart';

final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>();

final Stopwatch _startupStopwatch = Stopwatch();

void _startupLog(String message) {
  debugPrint(
    '[STARTUP] ${_startupStopwatch.elapsedMilliseconds}ms - $message',
  );
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message,) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'BACKGROUND MESSAGE: ${message.data['title'] ?? ''}',
  );

  if (message.data['type']?.toString() == 'marketingCampaign') {
    await NotificationService.showCampaignFromBackground(
      Map<String, dynamic>.from(message.data),
    );
  }
}

Future<void> main() async {
  _startupStopwatch.start();
  _startupLog('main() started');

  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();

  FlutterNativeSplash.preserve(
    widgetsBinding: widgetsBinding,
  );

  try {
    _startupLog('Firebase initialization started');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FirebaseMessaging.onBackgroundMessage(
      _firebaseMessagingBackgroundHandler,
    );
    _startupLog('Firebase initialization completed');

  } catch (error, stackTrace) {
    debugPrint('Initialization error: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  _startupLog('runApp started');
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );

  // Notification channel/plugin setup is not required to render the first
  // frame. Initialize it immediately after the app is mounted.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    NotificationService().initialize().catchError((error, stackTrace) {
      debugPrint('Notification initialization error: $error');
      debugPrintStack(stackTrace: stackTrace);
    });
  });

  FlutterNativeSplash.remove();
  _startupLog('Native splash removed');
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp>
    with WidgetsBindingObserver {
  final MaintenanceModeController _maintenance =
      MaintenanceModeController.instance;

  final AppUpdateController _appUpdate =
      AppUpdateController.instance;

  late final Stream<User?> _authStateChanges =
  FirebaseAuth.instance.authStateChanges();

  bool _checkingLocation = false;
  bool _locationSupported = false;

  bool _versionCheckStarted = false;

  String? _locationCheckedUid;

  // A recent successful service-area result allows returning customers to
  // reach Home immediately while the current default address is revalidated.
  static const Duration _startupLocationCacheDuration = Duration(hours: 12);
  bool _lastSavedAddressCheckHadError = false;

  // Tracks when the app enters the background.
  DateTime? _backgroundedAt;

  // Previous maintenance values to avoid unnecessary rebuilds.
  bool _previousMaintenanceMode = false;
  bool _previousMaintenanceReady = false;
  String _previousMaintenanceMessage = '';
  String? _previousMaintenanceWindow;

  bool _previousUpdateRequired = false;
  bool _previousUpdateReady = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _maintenance.addListener(_onMaintenanceChanged);
    _appUpdate.addListener(_onAppUpdateChanged);

    _startupLog('MyApp initState');
    _initializeApp();

    ref.read(languageProvider.notifier).loadSavedLanguage();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      InternetService.instance.initialize();

      FirebaseAuth.instance.authStateChanges().listen((user) async {
        if (user != null) {
          await NotificationService().saveUserToken();
        }
      });
    });
  }

  // =========================================================
  // INITIALIZATION
  // =========================================================

  Future<void> _initializeApp() async {
    _startupLog('Remote maintenance and app-version checks started');

    // These checks are independent reads. Run them concurrently so startup
    // pays the duration of the slower request rather than their sum.
    // The UI remains behind the existing loading screen until both are ready,
    // preserving maintenance and mandatory-update enforcement.
    await Future.wait<void>([
      _maintenance.initialize().then((_) {
        _startupLog('Maintenance check completed');
      }),
      _appUpdate.initialize().then((_) {
        _startupLog('App-version check completed');
      }),
    ]);
    _versionCheckStarted = true;

    _startupLog('Remote maintenance and app-version checks completed');

    if (!mounted) return;

    _previousMaintenanceMode = _maintenance.isMaintenanceMode;
    _previousMaintenanceReady = _maintenance.isReady;
    _previousMaintenanceMessage = _maintenance.message;
    _previousMaintenanceWindow = _maintenance.maintenanceWindow;

    _previousUpdateRequired = _appUpdate.updateRequired;
    _previousUpdateReady = _appUpdate.isReady;

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _startVersionCheckIfNeeded() async {
    if (!mounted || _maintenance.isMaintenanceMode) return;

    if (!_versionCheckStarted) {
      _versionCheckStarted = true;
      await _appUpdate.initialize();
    }

    if (!mounted) return;

    _previousUpdateRequired = _appUpdate.updateRequired;
    _previousUpdateReady = _appUpdate.isReady;

    if (mounted) {
      setState(() {});
    }
  }

  // =========================================================
  // MAINTENANCE MODE
  // =========================================================

  void _onMaintenanceChanged() {
    final wasMaintenanceMode = _previousMaintenanceMode;
    final isMaintenanceMode = _maintenance.isMaintenanceMode;

    final hasChanged =
        _previousMaintenanceReady != _maintenance.isReady ||
            wasMaintenanceMode != isMaintenanceMode ||
            _previousMaintenanceMessage != _maintenance.message ||
            _previousMaintenanceWindow !=
                _maintenance.maintenanceWindow;

    _previousMaintenanceMode = isMaintenanceMode;
    _previousMaintenanceReady = _maintenance.isReady;
    _previousMaintenanceMessage = _maintenance.message;
    _previousMaintenanceWindow = _maintenance.maintenanceWindow;

    if (mounted && hasChanged) {
      setState(() {});
    }

    if (wasMaintenanceMode && !isMaintenanceMode) {
      _startVersionCheckIfNeeded();
    }
  }

  // =========================================================
  // APP UPDATE
  // =========================================================

  void _onAppUpdateChanged() {
    final hasChanged =
        _previousUpdateRequired != _appUpdate.updateRequired ||
            _previousUpdateReady != _appUpdate.isReady;

    _previousUpdateRequired = _appUpdate.updateRequired;
    _previousUpdateReady = _appUpdate.isReady;

    if (mounted && hasChanged) {
      setState(() {});
    }
  }

  // =========================================================
  // MAINTENANCE RETRY
  // =========================================================

  Future<void> _retryMaintenanceCheck() async {
    await _maintenance.refresh();

    if (!mounted) return;

    if (!_maintenance.isMaintenanceMode) {
      await _startVersionCheckIfNeeded();
    }
  }

  Future<bool> _hasSavedDefaultAddress() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final defaultAddressId =
      userDoc.data()?['defaultAddressId']?.toString();

      if (defaultAddressId == null || defaultAddressId
          .trim()
          .isEmpty) {
        return false;
      }

      final addressDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('addresses')
          .doc(defaultAddressId)
          .get();

      return addressDoc.exists;
    } catch (error, stackTrace) {
      debugPrint('Saved address existence check error: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  Future<void> _handleSelectedLocation(double latitude,
      double longitude,
      String address,) async {
    if (!mounted) return;

    try {
      // STEP 1: Validate the coordinates selected on the map.
      final isSupported =
      await ServiceAreaChecker.isCoordinatesSupported(
        latitude: latitude,
        longitude: longitude,
      );

      if (!mounted) return;

      if (!isSupported) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Sorry! We are currently not serving in this location. '
                  'Please select another location.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );

        return;
      }

      // STEP 2: Open the existing Add Address screen.
      final result = await navigatorKey.currentState?.push<bool>(
        MaterialPageRoute(
          builder: (context) =>
              AddAddressScreen(
                isDefaultAddress: true,
                initialLatitude: latitude,
                initialLongitude: longitude,
                initialAddress: address,

                // Close AddAddressScreen after successful save.
                onAddressSaved: () {
                  navigatorKey.currentState?.pop(true);
                },
              ),
        ),
      );

      if (!mounted) return;

      // STEP 3: Recheck the newly saved default address.
      if (result == true) {
        await _checkLocation();
      }
    } catch (error, stackTrace) {
      debugPrint('Selected location handling error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to process this location. Please try again.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // =========================================================
  // CHECK SAVED DEFAULT ADDRESS
  // =========================================================

  Future<bool> _hasRecentSuccessfulLocationCache(String uid) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final cachedUid = preferences.getString('startup_location_uid');
      final cachedAt = preferences.getInt('startup_location_validated_at');
      if (cachedUid != uid || cachedAt == null) return false;

      final age = DateTime.now().millisecondsSinceEpoch - cachedAt;
      return age >= 0 &&
          age <= _startupLocationCacheDuration.inMilliseconds;
    } catch (error) {
      debugPrint('Startup location cache read failed: $error');
      return false;
    }
  }

  Future<void> _saveSuccessfulLocationCache(String uid) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('startup_location_uid', uid);
      await preferences.setInt(
        'startup_location_validated_at',
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (error) {
      debugPrint('Startup location cache save failed: $error');
    }
  }

  Future<void> _clearSuccessfulLocationCache() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove('startup_location_uid');
      await preferences.remove('startup_location_validated_at');
    } catch (error) {
      debugPrint('Startup location cache clear failed: $error');
    }
  }

  /// Revalidates in the background after a cached successful result has
  /// already allowed the returning customer to see Home.
  Future<void> _revalidateCachedLocation(String uid) async {
    _startupLog('Background validation of cached location started');
    try {
      final savedAddressResult = await _checkSavedDefaultAddress(uid);
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;

      if (savedAddressResult == true) {
        await _saveSuccessfulLocationCache(uid);
        _startupLog('Background location validation confirmed supported');
        return;
      }

      if (savedAddressResult == false) {
        await _clearSuccessfulLocationCache();
        _startupLog('Background location validation found unsupported address');
        setState(() {
          _locationSupported = false;
          _locationCheckedUid = uid;
        });
        return;
      }

      // A transient Firestore failure must not revoke the last successful
      // result. If the profile was read successfully but no default address
      // exists, preserve the original GPS fallback behavior.
      if (_lastSavedAddressCheckHadError) {
        _startupLog('Background address check failed; retaining cached result');
        return;
      }

      final currentLocationSupported = await _checkCurrentDeviceLocation();
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;

      if (currentLocationSupported) {
        await _saveSuccessfulLocationCache(uid);
      } else {
        await _clearSuccessfulLocationCache();
      }

      setState(() {
        _locationSupported = currentLocationSupported;
        _locationCheckedUid = uid;
      });
    } catch (error, stackTrace) {
      // Keep the cached successful route during transient background failures.
      debugPrint('Background cached-location validation failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<bool?> _checkSavedDefaultAddress(String uid) async {
    _lastSavedAddressCheckHadError = false;
    final stageWatch = Stopwatch()..start();
    _startupLog('Saved default-address validation started');
    try {
      final firestore = FirebaseFirestore.instance;

      // Get user document.
      final userReadWatch = Stopwatch()..start();
      final userDoc = await firestore
          .collection('users')
          .doc(uid)
          .get();
      _startupLog(
        'User profile Firestore read completed '
        '(${userReadWatch.elapsedMilliseconds}ms)',
      );

      if (!userDoc.exists) {
        debugPrint('User document not found.');
        return null;
      }

      final userData = userDoc.data();

      final defaultAddressId =
      userData?['defaultAddressId']?.toString();

      // No default address saved.
      if (defaultAddressId == null ||
          defaultAddressId
              .trim()
              .isEmpty) {
        debugPrint('No default address found.');
        return null;
      }

      // Fetch saved default address.
      final addressReadWatch = Stopwatch()..start();
      final addressDoc = await firestore
          .collection('users')
          .doc(uid)
          .collection('addresses')
          .doc(defaultAddressId)
          .get();
      _startupLog(
        'Default-address Firestore read completed '
        '(${addressReadWatch.elapsedMilliseconds}ms)',
      );

      if (!addressDoc.exists) {
        debugPrint('Default address document not found.');
        return null;
      }

      final addressData = addressDoc.data();

      if (addressData == null) {
        return null;
      }

      // Read saved coordinates.
      final latitude =
      (addressData['lat'] as num?)?.toDouble();

      final longitude =
      (addressData['lng'] as num?)?.toDouble();

      if (latitude == null || longitude == null) {
        debugPrint('Default address has no valid coordinates.');
        return null;
      }

      // Address records already store the city selected during address
      // creation. Validate that city directly first; this avoids a network-
      // dependent reverse-geocoding request on every cold app launch.
      // Keep coordinate reverse-geocoding as a fallback for older address
      // records that do not contain a city.
      final savedCity = addressData['city']?.toString().trim() ?? '';
      final bool? supported = savedCity.isNotEmpty
          ? await ServiceAreaChecker.isCitySupportedResult(savedCity)
          : await ServiceAreaChecker.isCoordinatesSupportedResult(
              latitude: latitude,
              longitude: longitude,
            );
      if (supported == null) {
        _lastSavedAddressCheckHadError = true;
      }

      _startupLog(
        'Saved default-address validation completed '
        '(${stageWatch.elapsedMilliseconds}ms)',
      );

      debugPrint(
        'Default address: $defaultAddressId | '
            'Latitude: $latitude | '
            'Longitude: $longitude | '
            'Supported: $supported',
      );

      return supported;
    } catch (error, stackTrace) {
      _lastSavedAddressCheckHadError = true;
      debugPrint('Saved default address check error: $error');
      debugPrintStack(stackTrace: stackTrace);

      return null;
    }
  }

  // =========================================================
  // CHECK CURRENT DEVICE LOCATION
  // Used ONLY when no usable default address exists.
  // =========================================================

  Future<bool> _checkCurrentDeviceLocation() async {
    try {
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        debugPrint('Device location services are disabled.');
        return false;
      }

      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        debugPrint('Location permission not granted.');
        return false;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      // Validate actual device coordinates.
      final supported =
      await ServiceAreaChecker.isCoordinatesSupported(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      debugPrint(
        'Device location: ${position.latitude}, '
            '${position.longitude} | Supported: $supported',
      );

      return supported;
    } catch (error, stackTrace) {
      debugPrint('Current location check error: $error');
      debugPrintStack(stackTrace: stackTrace);

      return false;
    }
  }

  // =========================================================
  // MAIN LOCATION CHECK
  // =========================================================

  Future<void> _checkLocation() async {
    if (!mounted) return;

    final locationWatch = Stopwatch()..start();
    _startupLog('Location gate started');

    final user = FirebaseAuth.instance.currentUser;

    // No logged-in user: location must not block login.
    if (user == null) {
      setState(() {
        _checkingLocation = false;
        _locationSupported = false;
        _locationCheckedUid = null;
      });

      return;
    }

    setState(() {
      _checkingLocation = true;
    });

    // Returning customers with a recent successful validation can enter Home
    // immediately. The exact current default address is still revalidated in
    // the background, and an unsupported result switches to the existing
    // Unsupported Location screen.
    if (await _hasRecentSuccessfulLocationCache(user.uid)) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      _startupLog('Recent successful location cache found; allowing Home');
      setState(() {
        _locationSupported = true;
        _checkingLocation = false;
        _locationCheckedUid = user.uid;
      });
      unawaited(_revalidateCachedLocation(user.uid));
      return;
    }

    try {
      // STEP 1:
      // Always check saved default address first when there is no valid cache.
      final savedAddressResult =
      await _checkSavedDefaultAddress(user.uid);

      if (!mounted) return;

      // A saved default address exists and is supported.
      if (savedAddressResult == true) {
        await _saveSuccessfulLocationCache(user.uid);
        _startupLog('Location gate passed using saved address (${locationWatch.elapsedMilliseconds}ms)');
        setState(() {
          _locationSupported = true;
          _checkingLocation = false;
          _locationCheckedUid = user.uid;
        });

        return;
      }

      // A saved default address exists but is unsupported.
      // Do NOT silently fall back to device GPS.
      if (savedAddressResult == false) {
        await _clearSuccessfulLocationCache();
        _startupLog('Saved address is outside supported service area (${locationWatch.elapsedMilliseconds}ms)');
        setState(() {
          _locationSupported = false;
          _checkingLocation = false;
          _locationCheckedUid = user.uid;
        });

        return;
      }

      // STEP 2:
      // No usable default address exists.
      // Now check device GPS.
      _startupLog('No usable saved address; checking device location');
      final currentLocationSupported =
      await _checkCurrentDeviceLocation();

      if (!mounted) return;

      _startupLog('Device location validation completed (${locationWatch.elapsedMilliseconds}ms)');
      if (currentLocationSupported) {
        await _saveSuccessfulLocationCache(user.uid);
      } else {
        await _clearSuccessfulLocationCache();
      }
      setState(() {
        _locationSupported = currentLocationSupported;
        _checkingLocation = false;
        _locationCheckedUid = user.uid;
      });
    } catch (error, stackTrace) {
      debugPrint('Location check error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _locationSupported = false;
        _checkingLocation = false;
        _locationCheckedUid = user.uid;
      });
    }
  }

  // =========================================================
  // AUTHENTICATION LOCATION CHECK
  // =========================================================

  void _startLocationCheckIfNeeded(User user) {
    if (!mounted ||
        _maintenance.isMaintenanceMode ||
        !_appUpdate.isReady ||
        _appUpdate.updateRequired ||
        _checkingLocation ||
        _locationCheckedUid == user.uid) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (_locationCheckedUid != user.uid &&
          !_checkingLocation) {
        _checkLocation();
      }
    });
  }

  // =========================================================
  // APP LIFECYCLE
  // =========================================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      InternetService.instance.checkAndUpdate();

      if (!_maintenance.isMaintenanceMode &&
          _appUpdate.isReady) {
        _appUpdate.refresh();
      } else if (!_maintenance.isMaintenanceMode) {
        _startVersionCheckIfNeeded();
      }

      final backgroundedAt = _backgroundedAt;
      _backgroundedAt = null;

      if (backgroundedAt == null) return;

      final backgroundDuration =
      DateTime.now().difference(backgroundedAt);

      if (backgroundDuration >= const Duration(minutes: 5)) {
        _maintenance.refresh();
      }
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(languageProvider);

    return MaterialApp(
      navigatorKey: navigatorKey,
      locale: locale,
      supportedLocales: AppLanguages.supportedLocales,
      localizationsDelegates:
      AppLocalizations.localizationsDelegates,
      debugShowCheckedModeBanner: false,
      title: 'The Wash',

      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        textTheme: const TextTheme(
          displayLarge: TextStyle(height: 1.2, fontWeight: FontWeight.w500),
          displayMedium: TextStyle(height: 1.2, fontWeight: FontWeight.w500),
          displaySmall: TextStyle(height: 1.2, fontWeight: FontWeight.w500),
          headlineLarge: TextStyle(height: 1.25, fontWeight: FontWeight.w500),
          headlineMedium: TextStyle(height: 1.25, fontWeight: FontWeight.w500),
          headlineSmall: TextStyle(height: 1.25, fontWeight: FontWeight.w500),
          titleLarge: TextStyle(height: 1.3, fontWeight: FontWeight.w500),
          titleMedium: TextStyle(height: 1.3, fontWeight: FontWeight.w500),
          titleSmall: TextStyle(height: 1.3, fontWeight: FontWeight.w500),
          bodyLarge: TextStyle(height: 1.5, fontWeight: FontWeight.w400),
          bodyMedium: TextStyle(height: 1.5, fontWeight: FontWeight.w400),
          bodySmall: TextStyle(height: 1.4, fontWeight: FontWeight.w400),
          labelLarge: TextStyle(fontWeight: FontWeight.w500),
          labelMedium: TextStyle(fontWeight: FontWeight.w500),
          labelSmall: TextStyle(fontWeight: FontWeight.w500),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF5E00),
          brightness: Brightness.light,
        ).copyWith(
          primary: const Color(0xFFFF5E00),
          secondary: const Color(0xFF424242),
        ),
        scaffoldBackgroundColor: Colors.white,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            textStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w500,
              fontSize: 16,
            ),
          ),
        ),
      ),

      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);

        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: const TextScaler.linear(1.0),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child ?? const SizedBox.shrink(),

              if (!_maintenance.isReady)
                const Positioned.fill(
                  child: AppLoadingScreen(),
                )
              else
                if (_maintenance.isMaintenanceMode)
                  Positioned.fill(
                    child: MaintenanceScreen(
                      message: _maintenance.message,
                      estimatedWindow:
                      _maintenance.maintenanceWindow,
                      onRetry: _retryMaintenanceCheck,
                    ),
                  )
                else
                  if (_appUpdate.isReady &&
                      _appUpdate.updateRequired)
                    Positioned.fill(
                      child: UpdateRequiredScreen(
                        currentVersion: _appUpdate.currentVersion,
                        requiredVersion: _appUpdate.requiredVersion,
                        storeUrl: _appUpdate.storeUrl,
                      ),
                    ),
            ],
          ),
        );
      },

      home: _buildAppHome(),
    );
  }

  // =========================================================
  // APP HOME / AUTHENTICATION FLOW
  // =========================================================

  Widget _buildAppHome() {
    if (!_maintenance.isReady ||
        _maintenance.isMaintenanceMode ||
        !_appUpdate.isReady ||
        _appUpdate.updateRequired) {
      return const AppLoadingScreen();
    }

    return StreamBuilder<User?>(
      stream: _authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          _startupLog('Waiting for Firebase authentication state');
          return const AppLoadingScreen();
        }

        final user = snapshot.data;

        // IMPORTANT:
        // Location must never block login.
        if (user == null) {
          _startupLog('Unauthenticated route ready');
          return const LoginScreen();
        }

        // Check location only after authentication.
        _startLocationCheckIfNeeded(user);

        if (_checkingLocation ||
            _locationCheckedUid != user.uid) {
          return const AppLoadingScreen();
        }

        if (!_locationSupported) {
          return UnsupportedLocationScreen(
            onRetry: _checkLocation,
            onCheckSavedLocation: _hasSavedDefaultAddress,
            onLocationSelected: _handleSelectedLocation,
          );
        }

        _startupLog('HomeScreen route ready');
        return const HomeScreen();
      },
    );
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _maintenance.removeListener(_onMaintenanceChanged);
    _appUpdate.removeListener(_onAppUpdateChanged);

    super.dispose();
  }
}