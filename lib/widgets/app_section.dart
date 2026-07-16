import 'package:flutter/material.dart';
import '../utils/app_spacing.dart';

class AppSection extends StatelessWidget {
  final String title;
  final Widget? child;
  final Widget? action;

  /// NEW STATES
  final bool isLoading;
  final bool isEmpty;
  final Widget? skeleton;
  final Widget? emptyWidget;

  const AppSection({
    super.key,
    required this.title,
    this.child,
    this.action,
    this.isLoading = false,
    this.isEmpty = false,
    this.skeleton,
    this.emptyWidget,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;

    /// 🔹 PRIORITY: Loading → Empty → Content
    if (isLoading) {
      content = skeleton ?? _defaultSkeleton();
    } else if (isEmpty) {
      content = emptyWidget ?? _defaultEmpty();
    } else {
      content = child ?? const SizedBox();
    }

    return Padding(
      padding: screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// TITLE ROW
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (action != null) action!,
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          /// CONTENT (dynamic)
          content,

          const SizedBox(height: AppSpacing.sectionGap),
        ],
      ),
    );
  }

  /// 🔥 DEFAULT SKELETON
  Widget _defaultSkeleton() {
    return Column(
      children: List.generate(
        3,
            (index) =>
            Container(
              height: 120,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
      ),
    );
  }

  /// 🔥 DEFAULT EMPTY
  Widget _defaultEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Center(
        child: Text(
          "No data available",
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ),
    );
  }
}