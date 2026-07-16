import 'package:cloud_firestore/cloud_firestore.dart';

class SettingsService {

  /// CREATE DEFAULT SETTINGS
  static Future<void> createDefaultSettings(String uid,) async {
    final doc = FirebaseFirestore.instance
        .collection('settings')
        .doc(uid);

    final snapshot = await doc.get();

    if (!snapshot.exists) {
      await doc.set({

        /// NOTIFICATION CHANNELS
        "channels": {
          "push": true,
          "whatsapp": false,
          "email": false,
        },

        /// NOTIFICATION TYPES
        "types": {
          "bookingUpdates": true,
          "serviceReminders": true,
          "offers": true,
          "walletUpdates": true,
        },

        /// USER PREFERENCES
        "preferences": {
          "sound": true,
          "vibration": true,
        },

        /// TIMESTAMPS
        "createdAt": FieldValue.serverTimestamp(),
        "updatedAt": FieldValue.serverTimestamp(),
      });
    }
  }

  /// UPDATE SINGLE SETTING
  static Future<void> updateSetting({
    required String uid,
    required String path,
    required bool value,
  }) async {
    await FirebaseFirestore.instance
        .collection('settings')
        .doc(uid)
        .update({

      path: value,
      "updatedAt": FieldValue.serverTimestamp(),

    });
  }
}