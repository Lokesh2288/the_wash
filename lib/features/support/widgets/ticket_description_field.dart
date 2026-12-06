import 'package:flutter/material.dart';

import '../theme/support_theme.dart';
import '../utils/support_validators.dart';

class TicketDescriptionField extends StatelessWidget {
  const TicketDescriptionField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  static const int _maxLength = 1000;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final remaining =
        SupportValidators.remainingDescriptionCharacters(value.text);
        final exceeded = remaining < 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Description',
              style: SupportTextStyles.subtitle,
            ),
            const SizedBox(height: SupportSpacing.xs),
            const Text(
              'Describe your issue in detail so our team can assist you faster.',
              style: SupportTextStyles.caption,
            ),
            const SizedBox(height: SupportSpacing.sm),
            TextFormField(
              controller: controller,
              enabled: enabled,
              validator: SupportValidators.validateDescription,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 5,
              maxLines: 8,
              maxLength: _maxLength,
              onChanged: onChanged,
              style: SupportTextStyles.body.copyWith(
                color: SupportColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText:
                'Example: I booked a Car Wash for today at 10:00 AM, and payment was deducted while status is still pending.',
                hintStyle: SupportTextStyles.body.copyWith(
                  color: SupportColors.textHint,
                ),
                contentPadding: const EdgeInsets.all(SupportSpacing.md),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: SupportColors.textHint,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Include booking ID, payment reference, or timestamps if relevant.',
                    style: SupportTextStyles.caption,
                  ),
                ),
                const SizedBox(width: SupportSpacing.sm),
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