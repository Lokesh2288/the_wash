import 'package:flutter/material.dart';

import '../../theme/support_theme.dart';
import 'my_tickets_controller.dart';

class MyTicketsSearch extends StatelessWidget {
  const MyTicketsSearch({
    super.key,
    required this.controller,
  });

  final MyTicketsController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller.searchController,
      onChanged: controller.updateSearch,
      textInputAction: TextInputAction.search,
      style: SupportTextStyles.body.copyWith(
        color: SupportColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: 'Search by ticket ID, subject, or booking...',
        hintStyle: SupportTextStyles.body.copyWith(
          color: SupportColors.textHint,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: SupportColors.primary,
        ),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller.searchController,
          builder: (context, value, child) {
            if (value.text.isEmpty) {
              return const SizedBox.shrink();
            }

            return IconButton(
              tooltip: 'Clear search',
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: SupportColors.textSecondary,
              ),
              onPressed: controller.clearSearch,
            );
          },
        ),
        filled: true,
        fillColor: SupportColors.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SupportSpacing.md,
          vertical: 14,
        ),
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
      ),
    );
  }
}