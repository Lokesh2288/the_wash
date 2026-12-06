import 'package:flutter/material.dart';

import '../../theme/support_theme.dart';

class SubmitTicketButton extends StatelessWidget {
  const SubmitTicketButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.text = 'Submit Ticket',
  });

  final VoidCallback? onPressed;
  final bool loading;
  final String text;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = !loading && onPressed != null;

    return AnimatedOpacity(
      duration: SupportAnimation.fast,
      opacity: isEnabled || loading ? 1.0 : 0.55,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: isEnabled || loading
              ? const LinearGradient(
            colors: [
              SupportColors.primary,
              SupportColors.secondary,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          )
              : null,
          color: isEnabled || loading ? null : SupportColors.divider,
          borderRadius: SupportRadius.md,
          boxShadow: isEnabled
              ? SupportShadows.primary(SupportColors.primary)
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isEnabled ? onPressed : null,
            borderRadius: SupportRadius.md,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: SupportSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  else
                    const Icon(
                      Icons.send_rounded,
                      size: 19,
                      color: Colors.white,
                    ),
                  const SizedBox(width: SupportSpacing.sm),
                  Text(
                    loading ? 'Submitting...' : text,
                    style: SupportTextStyles.button.copyWith(
                      color: isEnabled || loading
                          ? Colors.white
                          : SupportColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}