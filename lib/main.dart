import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/localization/app_languages.dart';
import 'core/localization/language_provider.dart';
import 'generated/l10n/app_localizations.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:geolocator/geolocator.dart';
import 'firebase_options.dart';
import 'services/internet_service.dart';
import 'services/notification_service.dart';
import 'services/service_area_checker.dart';
import 'package:the_wash/services/location_helper.dart';
import 'screens/home_screen.dart';
import 'screens/app_loading_screen.dart';
import 'screens/login_screen.dart';
import 'screens/unsupported_location_screen.dart';

final GlobalKey<NavigatorState>
navigatorKey =
GlobalKey<NavigatorState>();

/// BACKGROUND HANDLER
@pragma('vm:entry-point')
Future<void>
_firebaseMessagingBackgroundHandler(RemoteMessage message,) async {
  await Firebase.initializeApp(
    options:
    DefaultFirebaseOptions
        .currentPlatform,
  );

  debugPrint('BACKGROUND MESSAGE: ${message.data['title'] ?? ''}');

  // Marketing campaigns are data-only so Flutter can render their CTA button.
  // Keep existing transactional notification handling unchanged.
  if (message.data['type']?.toString() == 'marketingCampaign') {
    await NotificationService.showCampaignFromBackground(
      Map<String, dynamic>.from(message.data),
    );
  }
}

Future<void> main() async {
  WidgetsBinding widgetsBinding =
  WidgetsFlutterBinding
      .ensureInitialized();

  FlutterNativeSplash.preserve(
    widgetsBinding:
    widgetsBinding,
  );

  try {

    /// FIREBASE INIT
    await Firebase.initializeApp(
      options:
      DefaultFirebaseOptions
          .currentPlatform,
    );

    /// BACKGROUND HANDLER
    FirebaseMessaging
        .onBackgroundMessage(
      _firebaseMessagingBackgroundHandler,
    );

    /// INITIALIZE NOTIFICATIONS
    final notificationService =
    NotificationService();

    await notificationService
        .initialize();
  } catch (e) {
    debugPrint(
      "Initialization error: $e",
    );
  }

  runApp(

    const ProviderScope(
      child: MyApp(),
    ),
  );

  FlutterNativeSplash.remove();
}

class MyApp extends ConsumerStatefulWidget {

  const MyApp({
    super.key,
  });

  @override
  ConsumerState<MyApp> createState() =>
      _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  bool _checkingLocation = true;
  bool _locationSupported = true;

  @override
  void initState() {
    super.initState();

    _checkLocation();
    // Restore the user's previously selected app language.
    ref.read(languageProvider.notifier).loadSavedLanguage();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = navigatorKey.currentContext ?? context;

      InternetService().initialize(ctx);

      FirebaseAuth.instance
          .authStateChanges()
          .listen((user) async {
        if (user != null) {
          await NotificationService()
              .saveUserToken();
        }
      });
    });
  }

  Future<void> _checkLocation() async {
    try {
      bool serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        await LocationHelper
            .checkLocationEnabled(context);

        if (!mounted) return;

        setState(() {
          _checkingLocation = false;
          _locationSupported = false;
        });

        return;
      }

      /// CHECK PERMISSION
      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission =
        await Geolocator.requestPermission();
      }

      /// ADD HERE 👇
      if (permission == LocationPermission.denied) {
        if (!mounted) return;

        setState(() {
          _checkingLocation = false;
          _locationSupported = false;
        });

        return;
      }

      /// ADD HERE 👇
      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;

        setState(() {
          _checkingLocation = false;
          _locationSupported = false;
        });

        return;
      }

      /// SERVICE AREA CHECK
      final supported =
      await ServiceAreaChecker
          .isLocationSupported();

      if (!mounted) return;

      setState(() {
        _locationSupported = supported;
        _checkingLocation = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _checkingLocation = false;
        _locationSupported = false;
      });
    }
  }

  @override
  Widget build(BuildContext context,) {
    final locale = ref.watch(languageProvider);

    if (_checkingLocation) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: const AppLoadingScreen(),
      );
    }
    return MaterialApp(

      navigatorKey: navigatorKey,
      locale: locale,
      supportedLocales: AppLanguages.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      debugShowCheckedModeBanner: false,

      title: 'The Wash',

      theme: ThemeData(

        useMaterial3: true,

        fontFamily: 'Poppins',

        textTheme:
        const TextTheme(

          displayLarge:
          TextStyle(
            height: 1.2,
          ),

          displayMedium:
          TextStyle(
            height: 1.2,
          ),

          bodyLarge:
          TextStyle(
            height: 1.5,
          ),

          bodyMedium:
          TextStyle(
            height: 1.5,
          ),
        ),

        colorScheme:
        ColorScheme.fromSeed(

          seedColor:
          const Color(
              0xFFFF8A00),

          brightness:
          Brightness.light,
        ),

        scaffoldBackgroundColor:
        Colors.white,

        elevatedButtonTheme:
        ElevatedButtonThemeData(

          style:
          ElevatedButton
              .styleFrom(

            textStyle:
            const TextStyle(

              fontFamily:
              'Poppins',

              fontWeight:
              FontWeight.w600,

              fontSize: 16,
            ),
          ),
        ),
      ),

      builder:
          (context, child) {
        final mediaQuery =
        MediaQuery.of(context);

        return MediaQuery(

          data:
          mediaQuery.copyWith(
            textScaleFactor: 1.0,
          ),

          child: child!,
        );
      },

      // Authentication must remain accessible even when location is
      // disabled, permission is denied, or the current area is unsupported.
      // Service-area restrictions should apply to service/booking flows,
      // not prevent customers from signing in.
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoadingScreen();
          }

          // Always allow unauthenticated users to reach the login screen.
          if (!snapshot.hasData) {
            return const LoginScreen();
          }

          // Keep the existing service-area restriction for signed-in users.
          if (!_locationSupported) {
            return UnsupportedLocationScreen(
              onRetry: _checkLocation,
            );
          }

          return const HomeScreen();
        },
      ),
    );
  }
}