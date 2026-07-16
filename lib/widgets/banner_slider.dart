import 'package:flutter/material.dart' hide CarouselController;
import 'package:carousel_slider/carousel_slider.dart';

import '../screens/service_detail_page.dart';
import 'dynamic_banner.dart';

class BannerSlider extends StatefulWidget {
  final List<Map<String, dynamic>> banners;

  const BannerSlider({
    super.key,
    required this.banners,
  });

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  int _currentIndex = 0;

  final CarouselSliderController _controller =
  CarouselSliderController();

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) {
      return const SizedBox();
    }

    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [

        ///==========================
        /// Banner Slider
        ///==========================
        CarouselSlider.builder(
          carouselController: _controller,
          itemCount: widget.banners.length,
          options: CarouselOptions(
            height: 300,
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 5),
            viewportFraction: 0.92,
            enlargeCenterPage: false,
            padEnds: false,
            enableInfiniteScroll: widget.banners.length > 1,
            onPageChanged: (index, reason) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
          itemBuilder: (context,
              index,
              realIndex,) {
            final banner = widget.banners[index];

            return GestureDetector(
              onTap: () => _handleBannerClick(banner),
              child: Container(
                margin: const EdgeInsets.only(
                  right: 12,
                  top: 8,
                  bottom: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                      color: Colors.black.withOpacity(.12),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),

                  ///==========================
                  /// Dynamic Banner
                  ///==========================
                  child: DynamicBanner(
                    banner: banner,
                  ),
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 12),

        ///==========================
        /// Indicators
        ///==========================
        if (widget.banners.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.banners.length,
                  (index) {
                final selected =
                    index == _currentIndex;

                return GestureDetector(
                  onTap: () {
                    _controller.animateToPage(index);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(
                      milliseconds: 250,
                    ),
                    curve: Curves.easeOut,

                    margin:
                    const EdgeInsets.symmetric(
                      horizontal: 3,
                    ),

                    width: selected ? 18 : 6,
                    height: 6,

                    decoration: BoxDecoration(
                      borderRadius:
                      BorderRadius.circular(10),
                      color: selected
                          ? (theme.brightness ==
                          Brightness.dark
                          ? Colors.white
                          : Colors.black87)
                          : (theme.brightness ==
                          Brightness.dark
                          ? Colors.white24
                          : Colors.black12),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  ///=========================================================
  /// Banner Click Handler
  ///=========================================================
  void _handleBannerClick(Map<String, dynamic> banner,) {
    final type =
    (banner["type"] ?? "").toString().toLowerCase();

    switch (type) {
      case "service":
        _openService(banner);
        break;

      case "category":
        _openCategory(banner);
        break;

      case "promo":
        _openPromo(banner);
        break;

      case "external":
        _openExternalLink(banner);
        break;

      default:
        break;
    }
  }

  ///=========================================================
  /// Open Service
  ///=========================================================
  void _openService(Map<String, dynamic> banner,) {
    final serviceId = banner["service_id"];

    if (serviceId == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ServiceDetailPage(
              serviceId: serviceId,
            ),
      ),
    );
  }

  ///=========================================================
  /// Open Category
  ///=========================================================
  void _openCategory(Map<String, dynamic> banner,) {
    final categoryId = banner["category_id"];

    if (categoryId == null) return;

    debugPrint(
      "Open Category : $categoryId",
    );

    // TODO:
    // Navigate to Category Screen
  }

  ///=========================================================
  /// Promo Banner
  ///=========================================================
  void _openPromo(Map<String, dynamic> banner,) {
    final code =
    (banner["code"] ?? "").toString();

    if (code.isEmpty) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Promo Code : $code",
        ),
      ),
    );
  }

  ///=========================================================
  /// External Link
  ///=========================================================
  void _openExternalLink(Map<String, dynamic> banner,) {
    final url =
    (banner["url"] ?? "").toString();

    if (url.isEmpty) return;

    debugPrint(
      "Open URL : $url",
    );

    // TODO:
    // launchUrl(Uri.parse(url));
  }
}