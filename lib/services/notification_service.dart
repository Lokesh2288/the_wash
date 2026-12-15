import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/services/maintenance_mode_controller.dart';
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

  static const AndroidNotificationChannel _serviceReminderChannel =
  AndroidNotificationChannel(
    'service_reminders_sound_v1',
    'Service Reminders',
    description: 'Custom sound for recurring service reminders.',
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
      onDidReceiveNotificationResponse: (response) {
        _processNotificationResponse(response);
      },
    );

    // Handle a local-notification tap that launched the app from terminated.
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
    await androidPlugin?.createNotificationChannel(
      _serviceReminderChannel,
    );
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
      } catch (error) {
        debugPrint(
          'Android local notification permission request: $error',
        );
      }
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      debugPrint(
        'FCM foreground message: '
            '${message.notification?.title ?? message.data['title']}',
      );
      // Notifications may still be displayed during maintenance. Only
      // navigation after a tap is blocked.
      await showLocalNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen(
          (RemoteMessage message) async {
        await _handleData(
          Map<String, dynamic>.from(message.data),
        );
      },
    );

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleData(
          Map<String, dynamic>.from(initialMessage.data),
        );
      });
    }

    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('FCM token refreshed.');
      await _saveToken(newToken);
    });

    _initialized = true;
    await saveUserToken();
  }

  Future<void> _processNotificationResponse(
      NotificationResponse response,) async {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;

    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return;

      final data = Map<String, dynamic>.from(decoded);

      if (await MaintenanceModeController.instance
          .shouldBlockNavigation()) {
        debugPrint(
          'Notification navigation blocked during maintenance.',
        );
        return;
      }

      if (response.actionId == 'campaign_action') {
        await _handleCampaignAction(data);
      } else {
        await _handleData(data);
      }
    } catch (error, stackTrace) {
      debugPrint('Invalid local notification payload: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  /// Background entry point used only to display data-only marketing campaigns.
  /// This executes in a background isolate, separate from the UI isolate.
  @pragma('vm:entry-point')
  static Future<void> showCampaignFromBackground(
      Map<String, dynamic> data,) async {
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
      actions: buttonText
          .trim()
          .isNotEmpty
          ? <AndroidNotificationAction>[
        AndroidNotificationAction(
          'campaign_action',
          buttonText,
          showsUserInterface: true,
        ),
      ]
          : null,
    );

    final id = DateTime
        .now()
        .millisecondsSinceEpoch
        .remainder(2147483647);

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
    } catch (error, stackTrace) {
      debugPrint('Unable to get/save FCM token: $error');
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
    } catch (error, stackTrace) {
      debugPrint('Firestore FCM token save failed: $error');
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

    final isBookingUpdate =
        data['type']?.toString() == 'bookingUpdates';
    final isServiceReminder =
        data['type']?.toString() == 'serviceReminder';
    final isMarketingCampaign =
        data['type']?.toString() == 'marketingCampaign';
    final buttonText = data['buttonText']?.toString() ?? '';

    final notificationId = DateTime
        .now()
        .millisecondsSinceEpoch
        .remainder(2147483647);

    final channelId = isBookingUpdate
        ? 'booking_updates_sound_v1'
        : isServiceReminder
        ? 'service_reminders_sound_v1'
        : 'high_importance_channel';

    final channelName = isBookingUpdate
        ? 'Booking Updates'
        : isServiceReminder
        ? 'Service Reminders'
        : 'High Importance Notifications';

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: isBookingUpdate
          ? 'Custom sound for booking status updates.'
          : isServiceReminder
          ? 'Custom sound for recurring service reminders.'
          : 'Used for service reminders and other notifications.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: (isBookingUpdate || isServiceReminder)
          ? const RawResourceAndroidNotificationSound(
        'notification_sound',
      )
          : null,
      actions: isMarketingCampaign && buttonText
          .trim()
          .isNotEmpty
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
      sound: (isBookingUpdate || isServiceReminder)
          ? 'notification_sound.wav'
          : null,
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

  Future<void> _handleCampaignAction(Map<String, dynamic> data,) async {
    if (await MaintenanceModeController.instance
        .shouldBlockNavigation()) {
      debugPrint(
        'Campaign navigation blocked during maintenance.',
      );
      return;
    }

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
      final services =
      FirebaseFirestore.instance.collection('services');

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

      // The setting may have changed while the service document was loading.
      if (await MaintenanceModeController.instance
          .shouldBlockNavigation()) {
        debugPrint(
          'Campaign navigation cancelled: maintenance is active.',
        );
        return;
      }

      NavigatorState? navigator;
      for (var i = 0; i < 40; i++) {
        navigator = navigatorKey.currentState;
        if (navigator != null && navigator.mounted) break;
        await Future.delayed(const Duration(milliseconds: 250));
      }

      navigator = navigatorKey.currentState;
      if (navigator == null || !navigator.mounted) {
        debugPrint(
          'CAMPAIGN NAVIGATION FAILED: Navigator is unavailable.',
        );
        return;
      }

      // Final guard immediately before pushing a route.
      if (await MaintenanceModeController.instance
          .shouldBlockNavigation()) {
        debugPrint(
          'Campaign navigation cancelled before route push.',
        );
        return;
      }

      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceDetailPage(serviceId: serviceId),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('CAMPAIGN SERVICE NAVIGATION ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _handleData(Map<String, dynamic> data) async {
    if (await MaintenanceModeController.instance
        .shouldBlockNavigation()) {
      debugPrint(
        'Notification navigation blocked during maintenance.',
      );
      return;
    }

    final type = data['type']?.toString();

    debugPrint('NOTIFICATION OPENED: $data');

    if (type == 'marketingCampaign') {
      await _handleCampaignAction(data);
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