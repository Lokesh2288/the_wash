import 'package:flutter/material.dart';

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
}

class CategorySelector extends StatelessWidget {
  final List<SupportCategory> categories;
  final SupportCategory? selectedCategory;
  final ValueChanged<SupportCategory> onSelected;

  const CategorySelector({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Issue Category",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 12),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.5,
          ),
          itemBuilder: (_, index) {
            final category = categories[index];

            final selected =
                selectedCategory?.id == category.id;

            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onSelected(category),
              child: AnimatedContainer(
                duration:
                const Duration(milliseconds: 220),
                padding:
                const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: selected
                      ? category.color.withOpacity(.15)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected
                        ? category.color
                        : Colors.grey.shade300,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      category.icon,
                      color: category.color,
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        category.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                    ),

                    if (selected)
                      Icon(
                        Icons.check_circle,
                        color: category.color,
                        size: 20,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}