import 'package:flutter/material.dart' hide CarouselController;
import 'package:carousel_slider/carousel_slider.dart';

import 'dynamic_banner.dart';
import '../core/services/app_settings_service.dart';

class BannerSlider extends StatefulWidget {
  final List<Map<String, dynamic>> banners;
  final double height;
  final EdgeInsetsGeometry margin;

  const BannerSlider({
    super.key,
    required this.banners,
    this.height = 164,
    this.margin = const EdgeInsets.only(right: 16),
  });

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  int _index = 0;

  final CarouselSliderController _controller =
  CarouselSliderController();

  late Future<Map<String, dynamic>> _settingsFuture;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings({bool forceRefresh = false}) {
    _settingsFuture = AppSettingsService.instance
        .getBannerSettings(forceRefresh: forceRefresh);
  }

  List<Map<String, dynamic>> get _visible {
    final now = DateTime.now();

    return widget.banners.where((b) {
      final active = b['isActive'] ?? b['is_active'] ?? true;

      if (active != true) return false;

      final end = b['end_date'];
      if (end != null) {
        try {
          final date = end is DateTime ? end : end.toDate();
          if (now.isAfter(date)) return false;
        } catch (_) {}
      }

      final start = b['start_date'];
      if (start != null) {
        try {
          final date = start is DateTime ? start : start.toDate();
          if (now.isBefore(date)) return false;
        } catch (_) {}
      }

      return true;
    }).toList()
      ..sort((a, b) {
        final priorityA = a['priority'] is num
            ? a['priority'] as num
            : 0;

        final priorityB = b['priority'] is num
            ? b['priority'] as num
            : 0;

        return priorityB.compareTo(priorityA);
      });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _settingsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        if (snapshot.hasError) {
          debugPrint(
            'Banner settings loading failed: ${snapshot.error}',
          );
          return const SizedBox.shrink();
        }

        final settings = snapshot.data ?? {};

        // Global banner switch.
        if (settings['enabled'] != true) {
          return const SizedBox.shrink();
        }

        final items = _visible;

        if (items.isEmpty) {
          return const SizedBox.shrink();
        }

        final configuredHeight = settings['bannerHeight'];
        final height = configuredHeight is num
            ? configuredHeight.toDouble()
            : widget.height;

        final interval = settings['intervalSeconds'];
        final intervalSeconds = interval is num
            ? interval.toInt().clamp(1, 60)
            : 3;

        final autoPlay = settings['autoPlay'] == true &&
            settings['bannerAutoScroll'] != false &&
            settings['autoScrollInterval'] != false;

        final indicatorStyle =
        (settings['indicatorStyle'] ?? 'worm')
            .toString()
            .toLowerCase();

        final showIndicator =
            items.length > 1 && indicatorStyle != 'none';

        final currentIndex = _index.clamp(0, items.length - 1);

        return Padding(
          padding: widget.margin,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CarouselSlider.builder(
                carouselController: _controller,
                itemCount: items.length,
                options: CarouselOptions(
                  height: height,
                  viewportFraction: items.length > 1 ? 0.92 : 1.0,
                  padEnds: false,

                  autoPlay: autoPlay && items.length > 1,
                  autoPlayInterval:
                  Duration(seconds: intervalSeconds),
                  autoPlayAnimationDuration:
                  const Duration(milliseconds: 450),
                  autoPlayCurve: Curves.easeInOut,

                  enableInfiniteScroll: items.length > 1,

                  onPageChanged: (i, _) {
                    if (mounted) {
                      setState(() => _index = i);
                    }
                  },
                ),
                itemBuilder: (context, i, _) {
                  return Padding(
                    padding: const EdgeInsets.only(
                      right: 10,
                      top: 3,
                      bottom: 3,
                    ),
                    child: DynamicBanner(
                      banner: items[i],
                      settings: settings,
                      onTap: () =>
                          _handleBannerClick(
                            context,
                            items[i],
                          ),
                    ),
                  );
                },
              ),

              if (showIndicator) ...[
                const SizedBox(height: 7),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(items.length, (i) {
                    final selected = i == currentIndex;

                    final isWorm = indicatorStyle == 'worm';

                    return GestureDetector(
                      onTap: () => _controller.animateToPage(i),
                      child: AnimatedContainer(
                        duration:
                        const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 3,
                        ),
                        width: selected && isWorm ? 17 : 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: selected
                              ? Theme
                              .of(context)
                              .colorScheme
                              .primary
                              : Theme
                              .of(context)
                              .dividerColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _handleBannerClick(BuildContext context,
      Map<String, dynamic> b,) {
    switch ((b['type'] ?? '').toString().toLowerCase()) {
      case 'promo':
        final code = (b['code'] ?? '').toString();

        if (code.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Promo code: $code'),
            ),
          );
        }
        break;

      case 'external':
        final url = (b['url'] ?? '').toString();

        if (url.isNotEmpty) {
          debugPrint('Banner external URL: $url');
        }
        break;

      case 'category':
        debugPrint('Open category: ${b['category_id']}');
        break;

      case 'service':
        debugPrint('Open service: ${b['service_id']}');
        break;
    }
  }
}