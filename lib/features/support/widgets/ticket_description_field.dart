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
        SupportValidators.remainingDescriptionCharacters(
          value.text,
        );

        final exceeded = remaining < 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Description",
              style: SupportTextStyles.heading,
            ),

            const SizedBox(height: SupportSpacing.sm),

            Text(
              "Describe your issue in detail so our support team can help you quickly.",
              style: SupportTextStyles.body,
            ),

            const SizedBox(height: SupportSpacing.sm),

            TextFormField(
              controller: controller,
              enabled: enabled,
              validator:
              SupportValidators.validateDescription,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 6,
              maxLines: 8,
              maxLength: _maxLength,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText:
                "Example:\n\nI booked a Car Wash for today at 10:00 AM.\nThe payment was deducted but the booking is still showing as pending.",
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 96),
                  child: Icon(
                    Icons.description_outlined,
                    color: SupportColors.primary,
                  ),
                ),
                counterText: "",
                filled: true,
                fillColor: Colors.white,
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
                    width: 2,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 6),

            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: SupportColors.textHint,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "Include booking details, payment reference or any information that may help resolve your issue.",
                    style: SupportTextStyles.caption,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            Align(
              alignment: Alignment.centerRight,
              child: Text(
                "$remaining / $_maxLength",
                style: SupportTextStyles.caption.copyWith(
                  color: exceeded
                      ? SupportColors.danger
                      : SupportColors.textHint,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}