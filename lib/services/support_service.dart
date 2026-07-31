import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/support_settings_model.dart';

class SupportService {
  SupportService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String _collection = 'supportSettings';
  static const String _document = 'config';

  /// Document reference
  DocumentReference<Map<String, dynamic>> get _settingsRef =>
      _firestore.collection(_collection).doc(_document);

  /// -------------------------------------------------------------------------
  /// Get support settings once
  /// -------------------------------------------------------------------------
  Future<SupportSettingsModel> getSupportSettings() async {
    try {
      final snapshot = await _settingsRef.get();

      if (!snapshot.exists) {
        return SupportSettingsModel.empty();
      }

      return SupportSettingsModel.fromMap(snapshot.data());
    } catch (e) {
      rethrow;
    }
  }

  /// -------------------------------------------------------------------------
  /// Listen to support settings
  /// -------------------------------------------------------------------------
  Stream<SupportSettingsModel> watchSupportSettings() {
    return _settingsRef.snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return SupportSettingsModel.empty();
      }

      return SupportSettingsModel.fromMap(snapshot.data());
    });
  }

  /// -------------------------------------------------------------------------
  /// Create or update settings
  /// (Useful for admin panel)
  /// -------------------------------------------------------------------------
  Future<void> saveSupportSettings(SupportSettingsModel settings,) async {
    await _settingsRef.set(
      settings.toMap(),
      SetOptions(merge: true),
    );
  }

  /// -------------------------------------------------------------------------
  /// Update online/offline status
  /// -------------------------------------------------------------------------
  Future<void> updateSupportStatus(bool isOnline,) async {
    await _settingsRef.update({
      'isSupportOnline': isOnline,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// -------------------------------------------------------------------------
  /// Update response time
  /// -------------------------------------------------------------------------
  Future<void> updateResponseTime(String responseTime,) async {
    await _settingsRef.update({
      'responseTime': responseTime,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// -------------------------------------------------------------------------
  /// Update working hours
  /// -------------------------------------------------------------------------
  Future<void> updateWorkingHours(String workingHours,) async {
    await _settingsRef.update({
      'workingHours': workingHours,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// -------------------------------------------------------------------------
  /// Enable / Disable individual support options
  /// -------------------------------------------------------------------------
  Future<void> updateFeature({
    required String field,
    required bool enabled,
  }) async {
    await _settingsRef.update({
      field: enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// -------------------------------------------------------------------------
  /// Update contact information
  /// -------------------------------------------------------------------------
  Future<void> updateContactInfo({
    String? phone,
    String? whatsapp,
    String? email,
  }) async {
    final Map<String, dynamic> data = {
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (phone != null) {
      data['phone'] = phone;
    }

    if (whatsapp != null) {
      data['whatsapp'] = whatsapp;
    }

    if (email != null) {
      data['email'] = email;
    }

    await _settingsRef.update(data);
  }
}