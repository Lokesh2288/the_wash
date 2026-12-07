import 'package:flutter/material.dart';

import '../theme/support_theme.dart';

class TicketSuccessDialog extends StatelessWidget {
  final String ticketId;
  final String ticketNumber;
  final String responseTime;
  final VoidCallback? onViewTickets;
  final VoidCallback? onGoHome;

  const TicketSuccessDialog({
    super.key,
    required this.ticketId,
    required this.ticketNumber,
    this.responseTime = 'Within 30 minutes',
    this.onViewTickets,
    this.onGoHome,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: SupportColors.card,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: SupportSpacing.lg,
        vertical: SupportSpacing.lg,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: SupportRadius.xl,
        side: const BorderSide(
          color: SupportColors.divider,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SupportSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            /// Success Badge
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [
                    SupportColors.primary,
                    SupportColors.secondary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: SupportShadows.primary(SupportColors.primary),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),

            const SizedBox(height: SupportSpacing.lg),

            const Text(
              'Ticket Submitted',
              style: SupportTextStyles.title,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: SupportSpacing.sm),

            const Text(
              'Your support request has been received and assigned a tracking ID.',
              textAlign: TextAlign.center,
              style: SupportTextStyles.body,
            ),

            const SizedBox(height: SupportSpacing.lg),

            /// Ticket Number Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: SupportSpacing.md,
                vertical: SupportSpacing.md,
              ),
              decoration: BoxDecoration(
                color: SupportColors.primary.withOpacity(0.07),
                borderRadius: SupportRadius.md,
                border: Border.all(
                  color: SupportColors.primary.withOpacity(0.25),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'TICKET NUMBER',
                    style: SupportTextStyles.caption.copyWith(
                      color: SupportColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: SupportSpacing.xs),
                  SelectableText(
                    ticketNumber,
                    style: SupportTextStyles.heading.copyWith(
                      fontSize: 20,
                      color: SupportColors.primary,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: SupportSpacing.md),

            /// Estimated Response Row
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: SupportSpacing.sm + 4,
                vertical: SupportSpacing.sm + 2,
              ),
              decoration: BoxDecoration(
                color: SupportColors.background,
                borderRadius: SupportRadius.sm,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: SupportColors.primary,
                  ),
                  const SizedBox(width: SupportSpacing.sm),
                  Expanded(
                    child: Text(
                      'Estimated response: $responseTime',
                      style: SupportTextStyles.caption.copyWith(
                        color: SupportColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: SupportSpacing.lg),

            /// Primary CTA
            Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    SupportColors.primary,
                    SupportColors.secondary,
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: SupportRadius.md,
                boxShadow: SupportShadows.primary(SupportColors.primary),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onViewTickets,
                  borderRadius: SupportRadius.md,
                  child: const Center(
                    child: Text(
                      'Track Ticket',
                      style: SupportTextStyles.button,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: SupportSpacing.sm + 4),

            /// Secondary CTA
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: onGoHome,
                style: OutlinedButton.styleFrom(
                  foregroundColor: SupportColors.textPrimary,
                  side: const BorderSide(
                    color: SupportColors.divider,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: SupportRadius.md,
                  ),
                ),
                child: Text(
                  'Back to Home',
                  style: SupportTextStyles.subtitle.copyWith(
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}