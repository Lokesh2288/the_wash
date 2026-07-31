import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:the_wash/main.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class InternetService {
  static final InternetService _instance =
  InternetService._internal();

  static InternetService get instance => _instance;

  factory InternetService() => _instance;

  InternetService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _isDialogShowing = false;

  Future<bool> checkInternet() async {
    final results = await Connectivity().checkConnectivity();

    final hasConnection =
    results.any((result) => result != ConnectivityResult.none);

    if (!hasConnection) return false;

    return await _hasRealInternet();
  }

  Timer? _timer;

  void initialize(BuildContext context) async {
    if (!(await checkInternet())) {
      _showNoInternetDialog(context);
    }

    _subscription?.cancel();

    _subscription =
        _connectivity.onConnectivityChanged.listen((_) async {
          // Ignore changes while app is not active
          if (WidgetsBinding.instance.lifecycleState !=
              AppLifecycleState.resumed) {
            return;
          }

          final hasInternet = await checkInternet();

          if (!hasInternet) {
            // Wait a moment to avoid false positives
            await Future.delayed(const Duration(seconds: 2));

            if (!(await checkInternet())) {
              _showNoInternetDialog(context);
            }
          } else {
            _hideDialog(context);
          }
        });

    /// extra check every 5 sec
    // _timer?.cancel();
    // _timer = Timer.periodic(
    //   const Duration(seconds: 5),
    //       (_) async {
    //     final hasInternet = await checkInternet();
    //
    //     if (!hasInternet) {
    //       _showNoInternetDialog(context);
    //     } else {
    //       _hideDialog(context);
    //     }
    //   },
    // );
  }

  Future<bool> _hasRealInternet() async {
    try {
      return await InternetConnection().hasInternetAccess;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    _subscription?.cancel();
    _timer?.cancel();
  }

  void _showNoInternetDialog(BuildContext context) {
    if (_isDialogShowing) return;

    _isDialogShowing = true;
    showDialog(
      context: navigatorKey.currentContext!,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (_) =>
          PopScope(
            canPop: false,
            child: Stack(
              children: [

                /// 🔹 BLUR BACKGROUND
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: Container(
                    color: Colors.black.withOpacity(0.25),
                  ),
                ),

                /// 🔹 CENTER DIALOG
                Center(
                  child: Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding:
                    const EdgeInsets.symmetric(horizontal: 30),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 25, vertical: 30),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [

                          /// IMAGE
                          Image.asset(
                            "assets/images/no_internet.png",
                            height: 130,
                          ),

                          const SizedBox(height: 20),

                          const Text(
                            "Whoops!",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 12),

                          const Text(
                            "Slow or no internet connections.\nPlease check your internet settings",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                              height: 1.5,
                            ),
                          ),

                          const SizedBox(height: 25),

                          /// GRADIENT BUTTON
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () async {
                                final hasInternet =
                                await InternetService()
                                    .checkInternet();

                                if (hasInternet) {
                                  Navigator
                                      .of(context, rootNavigator: true)
                                      .pop();
                                  _isDialogShowing = false;
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(30),
                                ),
                                elevation: 0,
                                backgroundColor:
                                Colors.transparent,
                              ),
                              child: Ink(
                                decoration: BoxDecoration(
                                  borderRadius:
                                  BorderRadius.circular(30),
                                  gradient:
                                  const LinearGradient(
                                    colors: [
                                      Color(0xFFFF8A00),
                                      Color(0xFFFF5E00),
                                    ],
                                  ),
                                ),
                                child: const Center(
                                  child: Text(
                                    "Try Again",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight:
                                      FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  void _hideDialog(BuildContext context) {
    if (!_isDialogShowing) return;

    try {
      Navigator.of(context, rootNavigator: true).pop();
    } catch (_) {}

    _isDialogShowing = false;
  }

}