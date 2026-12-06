import 'package:flutter/material.dart';

import '../theme/support_theme.dart';
import '../utils/support_validators.dart';

class TicketSubjectField extends StatelessWidget {
  const TicketSubjectField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  static const int _maxLength = 100;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final remaining =
        SupportValidators.remainingSubjectCharacters(value.text);
        final exceeded = remaining < 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Subject',
              style: SupportTextStyles.subtitle,
            ),
            const SizedBox(height: SupportSpacing.sm),
            TextFormField(
              controller: controller,
              enabled: enabled,
              validator: SupportValidators.validateSubject,
              textInputAction: TextInputAction.next,
              maxLength: _maxLength,
              onChanged: onChanged,
              style: SupportTextStyles.body.copyWith(
                color: SupportColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Enter a short summary of your issue',
                hintStyle: SupportTextStyles.body.copyWith(
                  color: SupportColors.textHint,
                ),
                prefixIcon: const Icon(
                  Icons.subject_rounded,
                  size: 20,
                  color: SupportColors.primary,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: SupportSpacing.md,
                  vertical: 14,
                ),
                counterText: '',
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
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Min 5 characters',
                  style: SupportTextStyles.caption,
                ),
                Text(
                  '$remaining / $_maxLength',
                  style: SupportTextStyles.caption.copyWith(
                    color: exceeded
                        ? SupportColors.danger
                        : SupportColors.textSecondary,
                    fontWeight: exceeded ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}