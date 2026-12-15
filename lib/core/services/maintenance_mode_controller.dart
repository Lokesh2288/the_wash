import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// App-wide, read-only maintenance state for the customer application.
///
/// Global settings are managed by the Admin API and stored in
/// `settings/customer_app`. This controller only reads that document.
class MaintenanceModeController extends ChangeNotifier {
  MaintenanceModeController._();

  static final MaintenanceModeController instance =
  MaintenanceModeController._();

  static const String _settingsCollection = 'settings';
  static const String _settingsDocument = 'customer_app';

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;
  Future<void>? _initialization;

  bool _isReady = false;
  bool _isMaintenanceMode = false;
  String _message = '';
  String _maintenanceWindow = '';

  bool get isReady => _isReady;

  bool get isMaintenanceMode => _isMaintenanceMode;

  String get message => _message;

  String get maintenanceWindow => _maintenanceWindow;

  DocumentReference<Map<String, dynamic>> get _settingsReference =>
      FirebaseFirestore.instance
          .collection(_settingsCollection)
          .doc(_settingsDocument);

  /// Performs the first authoritative server read, then starts live updates.
  Future<void> initialize() {
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      final snapshot = await _settingsReference.get(
        const GetOptions(source: Source.server),
      ).timeout(const Duration(seconds: 5));
      _applySettings(snapshot.data());
    } catch (error, stackTrace) {
      // Fail open if Firebase is unavailable so customers are not locked out
      // by a network/configuration failure. The live listener remains active.
      debugPrint('Maintenance settings initial read failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      _applySettings(null, forceDisabled: true);
    } finally {
      _isReady = true;
      notifyListeners();
    }

    _startLiveUpdates();
  }

  void _startLiveUpdates() {
    if (_subscription != null) return;

    _subscription = _settingsReference
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
        // Ignore cached snapshots. The first state is read from the server,
        // and a stale local cache must not undo a newer maintenance setting.
        if (snapshot.metadata.isFromCache) return;

        _applySettings(snapshot.data());
        _isReady = true;
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Maintenance settings listener failed: $error');
        debugPrintStack(stackTrace: stackTrace);
        // Preserve the last known state during transient listener errors.
      },
    );
  }

  void _applySettings(Map<String, dynamic>? settings, {
    bool forceDisabled = false,
  }) {
    if (forceDisabled) {
      _isMaintenanceMode = false;
      _message = '';
      _maintenanceWindow = '';
      return;
    }

    final data = settings ?? <String, dynamic>{};
    _isMaintenanceMode = data['maintenanceMode'] == true;
    _message = data['maintenanceMessage']?.toString() ?? '';
    _maintenanceWindow = data['maintenanceWindow']?.toString() ?? '';
  }

  /// Explicit server refresh, used when the app returns to the foreground
  /// and when the customer taps Try Again on the maintenance screen.
  Future<void> refresh() async {
    await initialize();

    try {
      final snapshot = await _settingsReference.get(
        const GetOptions(source: Source.server),
      );
      _applySettings(snapshot.data());
      _isReady = true;
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('Maintenance settings refresh failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      // Keep the last known state; do not accidentally unblock the app.
    }
  }

  /// Used by notification entry points before pushing a customer route.
  Future<bool> shouldBlockNavigation() async {
    await initialize();
    return _isMaintenanceMode;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    super.dispose();
  }
}