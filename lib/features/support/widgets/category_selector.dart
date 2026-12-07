import 'package:flutter/material.dart';

import '../theme/support_theme.dart';

class SupportCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  const SupportCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is SupportCategory &&
              runtimeType == other.runtimeType &&
              id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class CategorySelector extends StatelessWidget {
  final List<SupportCategory> categories;
  final SupportCategory? selectedCategory;
  final ValueChanged<SupportCategory> onSelected;
  final String? Function(SupportCategory?)? validator;
  final bool showTitle;

  const CategorySelector({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
    this.validator,
    this.showTitle = false,
  });

  SupportCategory? _resolveSelectedCategory() {
    final current = selectedCategory;
    if (current == null) return null;

    for (final item in categories) {
      if (item.id == current.id) {
        return item;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final activeCategory = _resolveSelectedCategory();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          const Text(
            'Issue Category',
            style: SupportTextStyles.subtitle,
          ),
          const SizedBox(height: SupportSpacing.sm),
        ],
        DropdownButtonFormField<SupportCategory>(
          value: activeCategory,
          isExpanded: true,
          validator: validator,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: SupportColors.textSecondary,
          ),
          dropdownColor: SupportColors.card,
          decoration: InputDecoration(
            hintText: 'Select an issue category',
            hintStyle: SupportTextStyles.body.copyWith(
              color: SupportColors.textHint,
            ),
            prefixIcon: activeCategory != null
                ? Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: activeCategory.color.withOpacity(0.14),
                  borderRadius: SupportRadius.xs,
                ),
                child: Icon(
                  activeCategory.icon,
                  size: 17,
                  color: activeCategory.color,
                ),
              ),
            )
                : const Icon(
              Icons.category_outlined,
              size: 20,
              color: SupportColors.primary,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: SupportSpacing.md,
              vertical: 14,
            ),
            filled: true,
            fillColor: SupportColors.card,
            border: OutlineInputBorder(
              borderRadius: SupportRadius.md,
              borderSide: const BorderSide(
                color: SupportColors.divider,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: SupportRadius.md,
              borderSide: const BorderSide(
                color: SupportColors.divider,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: SupportRadius.md,
              borderSide: const BorderSide(
                color: SupportColors.primary,
                width: 1.75,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: SupportRadius.md,
              borderSide: const BorderSide(
                color: SupportColors.danger,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: SupportRadius.md,
              borderSide: const BorderSide(
                color: SupportColors.danger,
                width: 1.75,
              ),
            ),
          ),
          items: categories.map((category) {
            return DropdownMenuItem<SupportCategory>(
              value: category,
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: category.color.withOpacity(0.12),
                      borderRadius: SupportRadius.xs,
                    ),
                    child: Icon(
                      category.icon,
                      size: 16,
                      color: category.color,
                    ),
                  ),
                  const SizedBox(width: SupportSpacing.sm + 2),
                  Expanded(
                    child: Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportTextStyles.body.copyWith(
                        color: SupportColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (category) {
            if (category != null) {
              onSelected(category);
            }
          },
        ),
      ],
    );
  }
}