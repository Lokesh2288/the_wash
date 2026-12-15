import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Blocking update prompt styled as a modern consumer-app bottom sheet
/// featuring the custom rocket launch illustration and brand colors.
class UpdateRequiredScreen extends StatefulWidget {
  final String currentVersion;
  final String requiredVersion;
  final String storeUrl;
  final String iconAssetPath;

  const UpdateRequiredScreen({
    super.key,
    required this.currentVersion,
    required this.requiredVersion,
    required this.storeUrl,
    // this.iconAssetPath = 'assets/images/app_update_icon.png',
    this.iconAssetPath = 'assets/images/rocket_launch.png',
  });

  @override
  State<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends State<UpdateRequiredScreen>
    with SingleTickerProviderStateMixin {
  static const Color _grey = Color(0xFF424242);
  static const Color _orange = Color(0xFFFF5E00);
  static const Color _darkOrange = Color(0xFFFF5E00);
  static const Color _mutedInk = Color(0xFF68686E);

  bool _openingStore = false;
  late final AnimationController _animController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _openStore() async {
    if (_openingStore) return;

    setState(() => _openingStore = true);

    try {
      final uri = Uri.tryParse(widget.storeUrl);

      if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) {
        throw Exception('Invalid app store URL.');
      }

      final isAllowedStore =
          uri.host == 'play.google.com' || uri.host == 'apps.apple.com';

      if (!isAllowedStore) {
        throw Exception('Unrecognized app store URL.');
      }

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showMessage('Unable to open the app store.');
      }
    } catch (error, stackTrace) {
      debugPrint('Store opening error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _showMessage('Unable to open the app store.');
      }
    } finally {
      if (mounted) {
        setState(() => _openingStore = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery
        .viewPaddingOf(context)
        .bottom;

    return PopScope(
      canPop: false,
      child: Material(
        color: Colors.black.withValues(alpha: 0.62),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: _slideAnimation,
              child: Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 24,
                      offset: Offset(0, -6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top Hero Illustration Banner (Matching reference layout)
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            _grey.withValues(alpha: 0.05),
                            Colors.white,
                          ],
                        ),
                      ),
                      child: Image.asset(
                        widget.iconAssetPath,
                        // height: 220,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                        const SizedBox(
                          height: 140,
                          child: Icon(
                            Icons.rocket_launch_rounded,
                            size: 64,
                            color: _darkOrange,
                          ),
                        ),
                      ),
                    ),

                    // Content & CTA Section
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        12,
                        24,
                        bottomInset > 0 ? bottomInset + 16 : 28,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Headline
                          const Text(
                            'New Update is available',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.5,
                              height: 1.2,
                              color: _grey,
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Description
                          const Text(
                            'We’ve made The Wash faster and more reliable. '
                                'Update to the latest version to continue booking and managing your services.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.5,
                              fontWeight: FontWeight.w400,
                              color: _mutedInk,
                            ),
                          ),
                          const SizedBox(height: 26),

                          // Primary CTA Button (Pill radius 30 & brand orange gradient)
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [_orange, _darkOrange],
                                ),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: _darkOrange.withValues(alpha: 0.28),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: _openingStore ? null : _openStore,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  disabledBackgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                child: _openingStore
                                    ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                                    : const Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Update Now',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Icon(
                                      Icons.arrow_outward_rounded,
                                      size: 19,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Footer Micro-copy
                          const Text(
                            'Update now to enjoy the latest improvements.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF9898A0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}