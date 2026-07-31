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
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: SupportColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: SupportRadius.md,
          ),
          textStyle: SupportTextStyles.button,
        ),
        icon: loading
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            valueColor: AlwaysStoppedAnimation<Color>(
              Colors.white,
            ),
          ),
        )
            : const Icon(Icons.send_rounded),
        label: Text(
          loading ? 'Submitting...' : text,
        ),
      ),
    );
  }
}