import 'package:flutter/material.dart';
import '../utils/app_spacing.dart';

class AppSection extends StatelessWidget {
  final String? title;
  final Widget? child;
  final Widget? action;

  final bool isLoading;
  final bool isEmpty;
  final Widget? skeleton;
  final Widget? emptyWidget;

  const AppSection({
    super.key,
    this.title,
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

    // Priority: Loading → Empty → Content
    if (isLoading) {
      content = skeleton ?? _defaultSkeleton();
    } else if (isEmpty) {
      content = emptyWidget ?? _defaultEmpty();
    } else {
      content = child ?? const SizedBox.shrink();
    }

    final hasTitle = title != null && title!.trim().isNotEmpty;
    final hasHeader = hasTitle || action != null;

    return Padding(
      padding: screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header (only when title or action exists)
          if (hasHeader) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (hasTitle)
                  Expanded(
                    child: Text(
                      title!,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else
                  const Spacer(),

                if (action != null) action!,
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Dynamic content
          content,

          const SizedBox(height: AppSpacing.sectionGap),
        ],
      ),
    );
  }

  Widget _defaultSkeleton() {
    return Column(
      children: List.generate(
        3,
            (index) =>
            Container(
              height: 120,
              margin: const EdgeInsets.only(
                bottom: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
      ),
    );
  }

  Widget _defaultEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Center(
        child: Text(
          'No data available',
          style: TextStyle(
            color: Colors.grey.shade600,
          ),
        ),
      ),
    );
  }
}