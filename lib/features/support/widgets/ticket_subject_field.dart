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
        SupportValidators.remainingSubjectCharacters(
          value.text,
        );

        final exceeded = remaining < 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Subject",
              style: SupportTextStyles.heading,
            ),

            const SizedBox(height: SupportSpacing.sm),

            TextFormField(
              controller: controller,
              enabled: enabled,
              validator:
              SupportValidators.validateSubject,
              textInputAction: TextInputAction.next,
              maxLength: _maxLength,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText:
                "Enter a short summary of your issue",
                prefixIcon: const Icon(
                  Icons.subject_rounded,
                  color: SupportColors.primary,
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