import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../main.dart';
import '../screens/service_detail_page.dart';
import '../screens/booking_details_page.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService _instance = NotificationService._();

  factory NotificationService() => _instance;

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _bookingChannel =
      AndroidNotificationChannel(
    'booking_updates_sound_v1',
    'Booking Updates',
    description: 'Custom sound for booking status updates.',
    importance: Importance.high,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('notification_sound'),
  );

  static const AndroidNotificationChannel _reminderChannel =
      AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'Used for service reminders and other notifications.',
    importance: Importance.high,
  );

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _processNotificationResponse,
    );

    // Handle a local-notification tap that launched the app from terminated.
    // The callback is deferred until Flutter has produced its first frame.
    final launchDetails =
        await _localNotifications.getNotificationAppLaunchDetails();

    if (launchDetails?.didNotificationLaunchApp == true) {
      final response = launchDetails?.notificationResponse;
      if (response != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _processNotificationResponse(response);
        });
      }
    }

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(_bookingChannel);
    await androidPlugin?.createNotificationChannel(_reminderChannel);

    final permission = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    debugPrint(
      'Notification permission: ${permission.authorizationStatus}',
    );

    if (Platform.isAndroid) {
      try {
        await androidPlugin?.requestNotificationsPermission();
      } catch (e) {
        debugPrint('Android local notification permission request: $e');
      }
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      debugPrint(
        'FCM foreground message: '
        '${message.notification?.title ?? message.data['title']}',
      );
      await showLocalNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleData(message.data);
    });

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleData(initialMessage.data);
      });
    }

    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('FCM token refreshed.');
      await _saveToken(newToken);
    });

    _initialized = true;
    await saveUserToken();
  }

  void _processNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;

    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return;

      final data = Map<String, dynamic>.from(decoded);

      if (response.actionId == 'campaign_action') {
        _handleCampaignAction(data);
      } else {
        _handleData(data);
      }
    } catch (e, stackTrace) {
      debugPrint('Invalid local notification payload: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  /// Background entry point used only to display data-only marketing campaigns.
  /// This executes in a background isolate, separate from the UI isolate.
  @pragma('vm:entry-point')
  static Future<void> showCampaignFromBackground(
    Map<String, dynamic> data,
  ) async {
    final plugin = FlutterLocalNotificationsPlugin();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await plugin.initialize(settings);

    final androidPlugin = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(_reminderChannel);

    final title = data['title']?.toString() ?? 'The Wash';
    final body = data['body']?.toString() ?? '';
    final buttonText = data['buttonText']?.toString() ?? '';

    final androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'High Importance Notifications',
      channelDescription: 'Marketing campaign notifications.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      actions: buttonText.trim().isNotEmpty
          ? <AndroidNotificationAction>[
              AndroidNotificationAction(
                'campaign_action',
                buttonText,
                showsUserInterface: true,
              ),
            ]
          : null,
    );

    final id = DateTime.now().millisecondsSinceEpoch.remainder(2147483647);

    await plugin.show(
      id,
      title,
      body,
      NotificationDetails(android: androidDetails),
      payload: jsonEncode(data),
    );
  }

  Future<void> saveUserToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('FCM token not saved: no authenticated user.');
      return;
    }

    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('FCM getToken() returned null/empty.');
        return;
      }
      await _saveToken(token);
    } catch (e, stackTrace) {
      debugPrint('Unable to get/save FCM token: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _saveToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || token.isEmpty) return;

    final userRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);
    final tokenRef = userRef.collection('tokens').doc(token);

    try {
      await userRef.set(
        {
          'fcmToken': token,
          'lastTokenUpdate': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await tokenRef.set(
        {
          'token': token,
          'platform': Platform.isAndroid ? 'android' : 'ios',
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      debugPrint('FCM token saved for user ${user.uid}.');
    } catch (e, stackTrace) {
      debugPrint('Firestore FCM token save failed: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> showLocalNotification(RemoteMessage message) async {
    final data = message.data;
    final title = message.notification?.title ??
        data['title']?.toString() ??
        'The Wash';
    final body =
        message.notification?.body ?? data['body']?.toString() ?? '';

    final isBookingUpdate = data['type']?.toString() == 'bookingUpdates';
    final isMarketingCampaign =
        data['type']?.toString() == 'marketingCampaign';
    final buttonText = data['buttonText']?.toString() ?? '';

    final notificationId =
        DateTime.now().millisecondsSinceEpoch.remainder(2147483647);

    final androidDetails = AndroidNotificationDetails(
      isBookingUpdate ? 'booking_updates_sound_v1' : 'high_importance_channel',
      isBookingUpdate ? 'Booking Updates' : 'High Importance Notifications',
      channelDescription: isBookingUpdate
          ? 'Custom sound for booking status updates.'
          : 'Used for service reminders and other notifications.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: isBookingUpdate
          ? const RawResourceAndroidNotificationSound('notification_sound')
          : null,
      actions: isMarketingCampaign && buttonText.trim().isNotEmpty
          ? <AndroidNotificationAction>[
              AndroidNotificationAction(
                'campaign_action',
                buttonText,
                showsUserInterface: true,
              ),
            ]
          : null,
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: isBookingUpdate ? 'notification_sound.wav' : null,
    );

    await _localNotifications.show(
      notificationId,
      title,
      body,
      NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      ),
      payload: jsonEncode(data),
    );
  }

  Future<void> _handleCampaignAction(Map<String, dynamic> data) async {
    final action = data['action'];
    final actionMap = action is Map
        ? Map<String, dynamic>.from(action)
        : <String, dynamic>{};

    final actionType = (data['actionType'] ?? actionMap['type'])
        ?.toString()
        .trim()
        .toLowerCase();

    final targetId = (data['targetId'] ?? actionMap['targetId'])
        ?.toString()
        .trim();

    debugPrint('CAMPAIGN ACTION TYPE: $actionType');
    debugPrint('CAMPAIGN TARGET ID: $targetId');

    if (targetId == null || targetId.isEmpty) {
      debugPrint('Campaign navigation skipped: targetId is missing.');
      return;
    }

    switch (actionType) {
      case 'service':
      case 'book_service':
        await _openCampaignService(targetId);
        break;

      case 'none':
      default:
        debugPrint('Unsupported campaign action: $actionType');
    }
  }

  Future<void> _openCampaignService(String targetId) async {
    try {
      final services = FirebaseFirestore.instance.collection('services');

      // targetId may be either a Firestore document ID or a service slug.
      DocumentSnapshot<Map<String, dynamic>>? serviceDoc;

      final directDoc = await services.doc(targetId).get();
      if (directDoc.exists) {
        serviceDoc = directDoc;
      } else {
        final result = await services
            .where('slug', isEqualTo: targetId)
            .limit(1)
            .get();

        if (result.docs.isNotEmpty) {
          serviceDoc = result.docs.first;
        }
      }

      if (serviceDoc == null || !serviceDoc.exists) {
        debugPrint('CAMPAIGN SERVICE NOT FOUND: $targetId');
        return;
      }

      final serviceId = serviceDoc.id;
      debugPrint('OPENING SERVICE DOCUMENT: $serviceId');
      debugPrint('SERVICE DATA: ${serviceDoc.data()}');

      // Wait for the app's main MaterialApp navigator to be ready.
      NavigatorState? navigator;
      for (var i = 0; i < 40; i++) {
        navigator = navigatorKey.currentState;
        if (navigator != null && navigator.mounted) break;
        await Future.delayed(const Duration(milliseconds: 250));
      }

      navigator = navigatorKey.currentState;
      if (navigator == null || !navigator.mounted) {
        debugPrint('CAMPAIGN NAVIGATION FAILED: Navigator is unavailable.');
        return;
      }

      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceDetailPage(serviceId: serviceId),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('CAMPAIGN SERVICE NAVIGATION ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _handleData(Map<String, dynamic> data) {
    final type = data['type']?.toString();

    debugPrint('NOTIFICATION OPENED: $data');

    if (type == 'marketingCampaign') {
      _handleCampaignAction(data);
      return;
    }

    if (type == 'serviceReminder') {
      final serviceId = data['serviceId']?.toString();
      if (serviceId == null || serviceId.isEmpty) return;

      navigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceDetailPage(serviceId: serviceId),
        ),
      );
      return;
    }

    if (type == 'bookingUpdates' ||
        data['actionType'] == 'booking_details') {
      final bookingId = data['actionId']?.toString();
      if (bookingId == null || bookingId.isEmpty) return;

      navigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => BookingDetailsPage(bookingId: bookingId),
        ),
      );
    }
  }
}
