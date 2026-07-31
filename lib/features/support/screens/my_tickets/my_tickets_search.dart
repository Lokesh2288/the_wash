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
      decoration: InputDecoration(
        hintText:
        'Search by ticket number, subject or booking...',
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: SupportColors.primary,
        ),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller.searchController,
          builder: (context, value, child) {
            if (value.text.isEmpty) {
              return const SizedBox.shrink();
            }

            return IconButton(
              tooltip: 'Clear',
              icon: const Icon(Icons.close_rounded),
              onPressed: controller.clearSearch,
            );
          },
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: SupportRadius.md,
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
            width: 2,
          ),
        ),
      ),
    );
  }
}