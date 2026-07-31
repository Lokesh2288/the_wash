import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../main.dart';
import '../screens/service_detail_page.dart';
import '../screens/booking_details_page.dart';

class NotificationService {

  final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin
  _localNotifications =
  FlutterLocalNotificationsPlugin();

  /// INIT
  Future<void> initialize() async {
    const AndroidInitializationSettings
    androidSettings =
    AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const InitializationSettings
    settings =
    InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse:
          (NotificationResponse response) {
        if (response.payload == null) return;

        final Map<String, dynamic> data =
        jsonDecode(response.payload!);

        final type = data["type"];

        if (type == "serviceReminder") {
          final serviceId = data["serviceId"];

          if (serviceId != null) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) =>
                    ServiceDetailPage(
                      serviceId: serviceId,
                    ),
              ),
            );
          }
        } else if (type == "bookingUpdates") {
          final bookingId = data["actionId"];

          if (bookingId != null) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) =>
                    BookingDetailsPage(
                      bookingId: bookingId,
                    ),
              ),
            );
          }
        }
      },
    );

    const AndroidNotificationChannel channel =
    AndroidNotificationChannel(

      'high_importance_channel',

      'High Importance Notifications',

      description:
      'Used for important notifications.',

      importance: Importance.high,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
      channel,
    );

    /// REQUEST PERMISSION
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    /// TOKEN REFRESH LISTENER
    FirebaseMessaging.instance
        .onTokenRefresh
        .listen((newToken) async {
      print(
        "TOKEN REFRESHED:",
      );

      print(newToken);

      await _saveToken(
        newToken,
      );
    });

    /// FOREGROUND MESSAGE
    FirebaseMessaging.onMessage.listen((RemoteMessage message,) {
      showLocalNotification(message);
    });

    /// APP OPEN FROM BACKGROUND NOTIFICATION
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message,) {
      _handleNotificationClick(message);
    });

    /// APP OPEN FROM TERMINATED STATE
    final initialMessage =
    await FirebaseMessaging.instance
        .getInitialMessage();

    if (initialMessage != null) {
      Future.delayed(
        const Duration(seconds: 2),
            () {
          _handleNotificationClick(
            initialMessage,
          );
        },
      );
    }
  }

  /// SAVE TOKEN AFTER LOGIN
  Future<void> saveUserToken() async {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final token =
    await _messaging.getToken();

    if (token == null) return;

    print(
      "CURRENT TOKEN:",
    );

    print(token);

    await _saveToken(
      token,
    );
  }

  /// SAVE TOKEN
  Future<void> _saveToken(String token,) async {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final tokenRef =
    FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('tokens')
        .doc(token);

    final tokenDoc =
    await tokenRef.get();

    /// AVOID DUPLICATES
    if (tokenDoc.exists) {
      print(
        "TOKEN ALREADY EXISTS",
      );

      return;
    }

    /// DELETE OLD TOKENS
    final oldTokens =
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('tokens')
        .get();

    for (final doc in oldTokens.docs) {
      await doc.reference.delete();
    }

    /// SAVE NEW TOKEN
    await tokenRef.set({

      "token": token,

      "platform":
      Platform.isAndroid
          ? "android"
          : "ios",

      "updatedAt":
      FieldValue.serverTimestamp(),

    });

    print(
      "TOKEN SAVED SUCCESSFULLY",
    );
  }

  Future<void> showLocalNotification(RemoteMessage message,) async {
    await _localNotifications.show(
      0,
      message.notification?.title ?? '',
      message.notification?.body ?? '',
      const NotificationDetails(

        android:
        AndroidNotificationDetails(

          'high_importance_channel',
          'High Importance Notifications',

          importance:
          Importance.max,

          priority:
          Priority.high,
        ),
      ),

      payload: jsonEncode(message.data),
    );
  }

  void _handleNotificationClick(RemoteMessage message) {
    final data = message.data;
    final type = data["type"];

    if (type == "serviceReminder") {
      final serviceId = data["serviceId"];

      if (serviceId != null) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) =>
                ServiceDetailPage(
                  serviceId: serviceId,
                ),
          ),
        );
      }
    } else if (type == "bookingUpdates") {
      final bookingId = data["actionId"];

      if (bookingId != null) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) =>
                BookingDetailsPage(
                  bookingId: bookingId,
                ),
          ),
        );
      }
    }
  }
}