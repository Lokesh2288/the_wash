import 'package:cloud_firestore/cloud_firestore.dart';

/// Read-only access to global application configuration stored in
/// `settings/{group}`. Admin writes must continue to use the Node.js API.
///
/// Per-user preferences stored in `settings/{uid}` are deliberately handled
/// by SettingsService and are not read or written here.
class AppSettingsService {
  AppSettingsService._({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  static final AppSettingsService instance = AppSettingsService._();

  final FirebaseFirestore _firestore;
  final Map<String, Map<String, dynamic>> _cache = {};
  final Map<String, DateTime> _loadedAt = {};
  final Map<String, Future<Map<String, dynamic>>> _inFlight = {};

  static const Duration cacheDuration = Duration(minutes: 10);

  /// Loads one settings document. Each group has an independent cache age.
  /// If Firestore is temporarily unavailable, a previously cached value is
  /// returned; otherwise the original error is rethrown to the caller.
  Future<Map<String, dynamic>> getGroup(
    String group, {
    bool forceRefresh = false,
  }) async {
    final cached = _cache[group];
    final loadedAt = _loadedAt[group];
    final isFresh = loadedAt != null &&
        DateTime.now().difference(loadedAt) < cacheDuration;

    if (!forceRefresh && cached != null && isFresh) {
      return Map<String, dynamic>.from(cached);
    }

    // Avoid duplicate simultaneous reads for the same settings group.
    final pending = _inFlight[group];
    if (pending != null) {
      try {
        return Map<String, dynamic>.from(await pending);
      } catch (_) {
        if (cached != null) return Map<String, dynamic>.from(cached);
        rethrow;
      }
    }

    final request = _loadGroup(group);
    _inFlight[group] = request;

    try {
      return Map<String, dynamic>.from(await request);
    } catch (_) {
      if (cached != null) return Map<String, dynamic>.from(cached);
      rethrow;
    } finally {
      // Do not remove a newer request if this request was superseded.
      if (identical(_inFlight[group], request)) {
        _inFlight.remove(group);
      }
    }
  }

  Future<Map<String, dynamic>> _loadGroup(String group) async {
    final snapshot = await _firestore.collection('settings').doc(group).get();
    final data = snapshot.data() ?? <String, dynamic>{};
    final result = Map<String, dynamic>.from(data);
    _cache[group] = result;
    _loadedAt[group] = DateTime.now();
    return result;
  }

  Future<Map<String, dynamic>> getGeneralSettings({bool forceRefresh = false}) =>
      getGroup('general', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getCompanySettings({bool forceRefresh = false}) =>
      getGroup('company', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getTaxSettings({bool forceRefresh = false}) =>
      getGroup('tax', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getInvoiceSettings({bool forceRefresh = false}) =>
      getGroup('invoice', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getBookingSettings({bool forceRefresh = false}) =>
      getGroup('booking', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getPricingSettings({bool forceRefresh = false}) =>
      getGroup('pricing', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getCancellationSettings({bool forceRefresh = false}) =>
      getGroup('cancellation', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getPaymentSettings({bool forceRefresh = false}) =>
      getGroup('payment', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getAgentAssignmentSettings({bool forceRefresh = false}) =>
      getGroup('agent_assignment', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getNotificationSettings({bool forceRefresh = false}) =>
      getGroup('notifications', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getCustomerAppSettings({bool forceRefresh = false}) =>
      getGroup('customer_app', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getSupportSettings({bool forceRefresh = false}) =>
      getGroup('support', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getReferralSettings({bool forceRefresh = false}) =>
      getGroup('referral', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getReviewSettings({bool forceRefresh = false}) =>
      getGroup('reviews', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getSecuritySettings({bool forceRefresh = false}) =>
      getGroup('security', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getLocalizationSettings({bool forceRefresh = false}) =>
      getGroup('localization', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getUiConfig({bool forceRefresh = false}) =>
      getGroup('ui_config', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getBannerSettings({bool forceRefresh = false}) =>
      getGroup('banner_settings', forceRefresh: forceRefresh);

  /// Clears one settings group's cache, or every cached group when omitted.
  void clearCache([String? group]) {
    if (group != null) {
      _cache.remove(group);
      _loadedAt.remove(group);
      return;
    }

    _cache.clear();
    _loadedAt.clear();
  }
}
