import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app_settings_service.dart';

class AppUpdateController extends ChangeNotifier {
  AppUpdateController._();

  static final AppUpdateController instance = AppUpdateController._();

  bool isReady = false;
  bool updateRequired = false;
  bool isChecking = false;

  String currentVersion = '';
  String requiredVersion = '';
  String storeUrl = '';

  String? errorMessage;

  Future<void>? _initialization;

  Future<void> initialize() {
    return _initialization ??= _checkVersion();
  }

  Future<void> refresh() async {
    await _checkVersion(forceRefresh: true);
  }

  Future<void> _checkVersion({
    bool forceRefresh = false,
  }) async {
    if (isChecking) return;

    isChecking = true;

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      currentVersion = packageInfo.version;

      final settings = await AppSettingsService.instance
          .getCustomerAppSettings(forceRefresh: forceRefresh)
          .timeout(const Duration(seconds: 5));

      final forceUpdate = settings['forceUpdate'] == true;

      if (!forceUpdate) {
        updateRequired = false;
        requiredVersion = '';
        storeUrl = '';
        errorMessage = null;
        isReady = true;
        return;
      }

      if (Platform.isAndroid) {
        requiredVersion =
            settings['minimumAndroidAppVersion']?.toString() ?? '';
        storeUrl = settings['androidStoreUrl']?.toString() ?? '';
      } else if (Platform.isIOS) {
        requiredVersion =
            settings['minimumIosAppVersion']?.toString() ?? '';
        storeUrl = settings['iosStoreUrl']?.toString() ?? '';
      } else {
        updateRequired = false;
        isReady = true;
        return;
      }

      if (!_isValidVersion(requiredVersion)) {
        throw Exception(
          'Minimum app version is not configured correctly.',
        );
      }

      final needsUpdate =
          _compareVersions(currentVersion, requiredVersion) < 0;

      if (needsUpdate &&
          !_isValidStoreUrl(storeUrl, Platform.isAndroid)) {
        throw Exception('The app store URL is missing or invalid.');
      }

      updateRequired = needsUpdate;
      errorMessage = null;
      isReady = true;
    } catch (error, stackTrace) {
      debugPrint('App version check error: $error');
      debugPrintStack(stackTrace: stackTrace);

      // Fail open on a settings/network error so customers are not
      // locked out because the configuration service is unavailable.
      errorMessage = error.toString();

      if (!isReady) {
        updateRequired = false;
        isReady = true;
      }
    } finally {
      isChecking = false;
      notifyListeners();
    }
  }

  bool _isValidVersion(String version) {
    return RegExp(r'^\d+(\.\d+)*$').hasMatch(version);
  }

  bool _isValidStoreUrl(String value, bool android) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https') return false;

    if (android) {
      return uri.host == 'play.google.com';
    }

    return uri.host == 'apps.apple.com';
  }

  int _compareVersions(String current, String minimum) {
    final currentParts = current.split('.').map(int.parse).toList();
    final minimumParts = minimum.split('.').map(int.parse).toList();

    final length = currentParts.length > minimumParts.length
        ? currentParts.length
        : minimumParts.length;

    for (var i = 0; i < length; i++) {
      final currentPart =
      i < currentParts.length ? currentParts[i] : 0;
      final minimumPart =
      i < minimumParts.length ? minimumParts[i] : 0;

      if (currentPart < minimumPart) return -1;
      if (currentPart > minimumPart) return 1;
    }

    return 0;
  }
}