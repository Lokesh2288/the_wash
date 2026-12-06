import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads public application configuration directly from Firestore.
/// Admin writes remain behind the Node.js admin API.
class AppSettingsService {
  AppSettingsService._();
  static final AppSettingsService instance = AppSettingsService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Map<String, Map<String, dynamic>> _cache = {};
  DateTime? _lastLoadedAt;
  static const Duration _cacheDuration = Duration(minutes: 10);

  Future<Map<String, dynamic>> getGroup(String group,
      {bool forceRefresh = false}) async {
    final isFresh = _lastLoadedAt != null &&
        DateTime.now().difference(_lastLoadedAt!) < _cacheDuration;
    if (!forceRefresh && isFresh && _cache.containsKey(group)) {
      return Map<String, dynamic>.from(_cache[group]!);
    }

    try {
      final snapshot = await _firestore.collection('settings').doc(group).get();
      final data = snapshot.data() ?? <String, dynamic>{};
      _cache[group] = Map<String, dynamic>.from(data);
      _lastLoadedAt = DateTime.now();
      return Map<String, dynamic>.from(data);
    } catch (error) {
      if (_cache.containsKey(group)) return Map<String, dynamic>.from(_cache[group]!);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getTaxSettings({bool forceRefresh = false}) =>
      getGroup('tax', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getCompanySettings({bool forceRefresh = false}) =>
      getGroup('company', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getInvoiceSettings({bool forceRefresh = false}) =>
      getGroup('invoice', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getLocalizationSettings({bool forceRefresh = false}) =>
      getGroup('localization', forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> getCancellationSettings({bool forceRefresh = false}) =>
      getGroup('cancellation', forceRefresh: forceRefresh);


  void clearCache() {
    _cache.clear();
    _lastLoadedAt = null;
  }
}
