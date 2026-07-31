import 'package:flutter/material.dart';

import '../../theme/support_theme.dart';

class EmptyTicketsView extends StatelessWidget {
  const EmptyTicketsView({
    super.key,
    this.isSearchResult = false,
    this.onCreateTicket,
  });

  /// True when search/filter returns no results
  final bool isSearchResult;

  /// Callback for "Raise Ticket" button
  final VoidCallback? onCreateTicket;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 110,
              width: 110,
              decoration: BoxDecoration(
                color: SupportColors.primary.withOpacity(.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                size: 56,
                color: SupportColors.primary,
              ),
            ),

            const SizedBox(height: 24),

            Text(
              isSearchResult
                  ? "No Tickets Found"
                  : "No Support Tickets Yet",
              style: SupportTextStyles.title,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),

            Text(
              isSearchResult
                  ? "Try changing your search or filter to find matching tickets."
                  : "Need help with a booking, payment or service?\nRaise a support ticket and our team will assist you.",
              textAlign: TextAlign.center,
              style: SupportTextStyles.body,
            ),

            const SizedBox(height: 32),

            if (!isSearchResult)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onCreateTicket,
                  style: FilledButton.styleFrom(
                    backgroundColor: SupportColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: SupportRadius.md,
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text(
                    "Raise Support Ticket",
                    style: SupportTextStyles.button,
                  ),
                ),
              ),

            if (isSearchResult)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SupportColors.primary,
                    side: const BorderSide(
                      color: SupportColors.primary,
                    ),
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: SupportRadius.md,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text("Clear Search"),
                ),
              ),
          ],
        ),
      ),
    );
  }
}