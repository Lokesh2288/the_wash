import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import 'package:the_wash/main.dart';

class InternetService {
  InternetService._internal();

  static final InternetService _instance =
  InternetService._internal();

  factory InternetService() => _instance;

  static InternetService get instance => _instance;

  final Connectivity _connectivity = Connectivity();
  final InternetConnection _internetConnection =
  InternetConnection();

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Timer? _debounceTimer;

  bool _initialized = false;
  bool _isDialogShowing = false;
  Future<void>? _activeUpdate;
  bool _isRetrying = false;
  bool _initialCheckFinished = false;
  bool? _lastKnownInternetStatus;

  Future<bool>? _activeCheck;

  static const Duration _debounceDuration = Duration(milliseconds: 650);
  static const Duration _connectivityTimeout = Duration(seconds: 3);
  static const Duration _internetTimeout = Duration(seconds: 5);
  static const Duration _initialCheckGrace = Duration(milliseconds: 1400);
  static const Duration _initialRetryDelay = Duration(milliseconds: 900);

  /// Initializes network monitoring exactly once.
  Future<void> initialize() async {
    if (_initialized) return;

    _initialized = true;

    // Listen for network connectivity changes.
    _subscription = _connectivity.onConnectivityChanged.listen(
      _onConnectivityChanged,
      onError: (error) {
        debugPrint('Connectivity listener error: $error');
      },
    );

    // Do not block app startup. Give Android's network stack time to settle,
    // then require two failed real-internet probes before showing the dialog.
    unawaited(_runInitialInternetCheck());
  }

  Future<void> _runInitialInternetCheck() async {
    await Future<void>.delayed(_initialCheckGrace);
    if (!_initialized) return;

    var hasInternet = await _performCheck();
    if (!hasInternet) {
      await Future<void>.delayed(_initialRetryDelay);
      if (!_initialized) return;
      hasInternet = await _performCheck();
    }

    // A successful connectivity event during the grace window takes priority
    // over an older failed probe that may have completed later.
    if (_lastKnownInternetStatus == true) hasInternet = true;
    _lastKnownInternetStatus = hasInternet;
    _initialCheckFinished = true;
    if (hasInternet) {
      _hideNoInternetDialog();
    } else {
      _showNoInternetDialog();
    }
  }

  /// Handles Wi-Fi/mobile network changes.
  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (WidgetsBinding.instance.lifecycleState !=
        AppLifecycleState.resumed) {
      return;
    }

    // Cancel previous pending check.
    _debounceTimer?.cancel();

    // Wait briefly for network transition to complete.
    _debounceTimer = Timer(
      _debounceDuration,
          () {
        checkAndUpdate();
      },
    );
  }

  /// Checks actual internet access.
  Future<bool> checkInternet() async {
    try {
      final results = await _connectivity
          .checkConnectivity()
          .timeout(_connectivityTimeout);

      final hasNetwork = results.any(
            (result) => result != ConnectivityResult.none,
      );

      if (!hasNetwork) return false;

      return await _hasRealInternet();
    } catch (error) {
      debugPrint('Internet check failed: $error');
      return false;
    }
  }

  Future<bool> _hasRealInternet() async {
    try {
      return await _internetConnection.hasInternetAccess
          .timeout(_internetTimeout, onTimeout: () => false);
    } catch (error) {
      debugPrint('Real internet check failed: $error');
      return false;
    }
  }

  /// Prevents multiple simultaneous checks.
  Future<bool> _performCheck() {
    if (_activeCheck != null) {
      return _activeCheck!;
    }

    _activeCheck = checkInternet();

    return _activeCheck!.whenComplete(() {
      _activeCheck = null;
    });
  }

  /// Checks internet and updates the no-internet dialog.
  /// Concurrent callers share one in-flight operation instead of dropping
  /// connectivity events while another check is running.
  Future<void> checkAndUpdate() {
    if (_activeUpdate != null) return _activeUpdate!;

    final operation = _checkAndUpdateInternal();
    _activeUpdate = operation;
    return operation.whenComplete(() {
      if (identical(_activeUpdate, operation)) {
        _activeUpdate = null;
      }
    });
  }

  Future<void> _checkAndUpdateInternal() async {
    try {
      final hasInternet = await _performCheck();
      _lastKnownInternetStatus = hasInternet;
      if (hasInternet) {
        _initialCheckFinished = true;
        _hideNoInternetDialog();
      } else if (_initialCheckFinished) {
        _showNoInternetDialog();
      } else {
        debugPrint('Ignoring initial transient internet-check failure; confirmation is pending.');
      }
    } catch (error, stackTrace) {
      debugPrint('Network update error: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  /// Manually checks internet when the customer taps Retry.
  Future<void> retryConnection() async {
    if (_isRetrying) return;

    _isRetrying = true;

    _updateDialog();

    try {
      final hasInternet = await _performCheck();

      _lastKnownInternetStatus = hasInternet;
      if (hasInternet) {
        _initialCheckFinished = true;
        _hideNoInternetDialog();
      }
    } catch (error) {
      debugPrint('Network retry error: $error');
    } finally {
      _isRetrying = false;
      _updateDialog();
    }
  }

  /// Displays the no-internet dialog.
  void _showNoInternetDialog() {
    if (_isDialogShowing) return;

    final navigator = navigatorKey.currentState;

    if (navigator == null || !navigator.mounted) {
      debugPrint('Navigator not ready for internet dialog.');
      return;
    }

    _isDialogShowing = true;

    showDialog<void>(
      context: navigator.context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: Stack(
            children: [
              BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: 6,
                  sigmaY: 6,
                ),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.25),
                ),
              ),
              Center(
                child: Dialog(
                  backgroundColor: Colors.transparent,
                  insetPadding: const EdgeInsets.symmetric(
                    horizontal: 30,
                  ),
                  child: StatefulBuilder(
                    builder: (context, setDialogState) {
                      return _buildDialogContent(
                        context,
                        setDialogState,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      _isDialogShowing = false;
      _isRetrying = false;
    });
  }

  Widget _buildDialogContent(BuildContext context,
      StateSetter setDialogState,) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 30,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/no_internet.png',
            height: 130,
          ),

          const SizedBox(height: 20),

          const Text(
            'Whoops!',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 22,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Slow or no internet connection.\n'
                'Please check your internet settings.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: Colors.grey,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 25),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isRetrying
                  ? null
                  : () async {
                setDialogState(() {
                  _isRetrying = true;
                });

                await retryConnection();

                if (context.mounted) {
                  setDialogState(() {});
                }
              },
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                elevation: 0,
                disabledBackgroundColor:
                Colors.transparent,
                backgroundColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFF5E00),
                      Color(0xFFFF5E00),
                    ],
                  ),
                ),
                child: Center(
                  child: _isRetrying
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor:
                      AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                    ),
                  )
                      : const Text(
                    'Try Again',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Updates the dialog when retry state changes.
  void _updateDialog() {
    // The StatefulBuilder updates the button during retry.
    // The retry callback also updates its local dialog state.
  }

  /// Closes the dialog when internet is restored.
  void _hideNoInternetDialog() {
    if (!_isDialogShowing) return;

    final navigator = navigatorKey.currentState;

    if (navigator == null || !navigator.mounted) return;

    if (navigator.canPop()) {
      navigator.pop();
    }

    _isDialogShowing = false;
    _isRetrying = false;
  }

  /// Stops network monitoring.
  void dispose() {
    _debounceTimer?.cancel();
    _subscription?.cancel();

    _subscription = null;
    _initialized = false;
    _isDialogShowing = false;
    _activeUpdate = null;
    _isRetrying = false;
    _activeCheck = null;
  }
}