import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class SupportShimmer extends StatelessWidget {
  const SupportShimmer({super.key});

  static const _baseColor = Color(0xFFE0E0E0);
  static const _highlightColor = Color(0xFFF5F5F5);

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: _baseColor,
      highlightColor: _highlightColor,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _HeaderShimmer(),

          const SizedBox(height: 24),

          const _TitleShimmer(),

          const SizedBox(height: 16),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (_, __) => const _ActionCardShimmer(),
          ),

          const SizedBox(height: 24),

          const _InfoCardShimmer(),

          const SizedBox(height: 16),

          const _InfoCardShimmer(),

          const SizedBox(height: 24),

          const _EmergencyCardShimmer(),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _HeaderShimmer extends StatelessWidget {
  const _HeaderShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _box(width: 110, height: 14),

          const SizedBox(height: 24),

          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),

              const SizedBox(width: 18),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _box(width: 170, height: 26),

                    const SizedBox(height: 12),

                    _box(height: 14),

                    const SizedBox(height: 8),

                    _box(width: 220, height: 14),
                  ],
                ),
              ),
            ],
          ),

          const Spacer(),

          _box(height: 52),
        ],
      ),
    );
  }
}

class _ActionCardShimmer extends StatelessWidget {
  const _ActionCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
          ),

          const Spacer(),

          _box(width: 90, height: 14),

          const SizedBox(height: 8),

          _box(width: 70, height: 12),
        ],
      ),
    );
  }
}

class _InfoCardShimmer extends StatelessWidget {
  const _InfoCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 84,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _box(width: 110, height: 12),

                const SizedBox(height: 10),

                _box(width: 170, height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmergencyCardShimmer extends StatelessWidget {
  const _EmergencyCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _box(width: 180, height: 22),

          const SizedBox(height: 18),

          _box(height: 14),

          const SizedBox(height: 8),

          _box(width: 220, height: 14),

          const SizedBox(height: 24),

          _box(height: 16),

          const SizedBox(height: 12),

          _box(height: 16),

          const SizedBox(height: 12),

          _box(height: 16),

          const Spacer(),

          _box(height: 50),
        ],
      ),
    );
  }
}

class _TitleShimmer extends StatelessWidget {
  const _TitleShimmer();

  @override
  Widget build(BuildContext context) {
    return _box(width: 140, height: 20);
  }
}

Widget _box({
  double? width,
  required double height,
}) {
  return Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
    ),
  );
}