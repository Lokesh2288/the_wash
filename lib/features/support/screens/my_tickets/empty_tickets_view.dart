import 'package:flutter/material.dart';

import '../../theme/support_theme.dart';

class EmptyTicketsView extends StatelessWidget {
  const EmptyTicketsView({
    super.key,
    this.isSearchResult = false,
    this.onCreateTicket,
    this.onClearFilters,
  });

  /// True when search/filter returns no results
  final bool isSearchResult;

  /// Callback for "Raise Ticket" button
  final VoidCallback? onCreateTicket;

  /// Callback to clear active search query and reset filter
  final VoidCallback? onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SupportSpacing.lg),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(SupportSpacing.lg),
          decoration: BoxDecoration(
            color: SupportColors.card,
            borderRadius: SupportRadius.lg,
            border: Border.all(
              color: SupportColors.divider,
            ),
            boxShadow: SupportShadows.card,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 84,
                width: 84,
                decoration: BoxDecoration(
                  color: SupportColors.primary.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSearchResult
                      ? Icons.search_off_rounded
                      : Icons.support_agent_rounded,
                  size: 42,
                  color: SupportColors.primary,
                ),
              ),
              const SizedBox(height: SupportSpacing.lg),
              Text(
                isSearchResult
                    ? 'No Matching Tickets'
                    : 'No Support Tickets Yet',
                style: SupportTextStyles.heading,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: SupportSpacing.sm),
              Text(
                isSearchResult
                    ? 'Try adjusting your search keywords or switching status filters.'
                    : 'Have an issue with a booking, payment, or service? Raise a ticket and our team will assist you.',
                textAlign: TextAlign.center,
                style: SupportTextStyles.body,
              ),
              const SizedBox(height: SupportSpacing.lg),
              if (!isSearchResult)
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
                      onTap: onCreateTicket,
                      borderRadius: SupportRadius.md,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_circle_outline_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: SupportSpacing.sm),
                          Text(
                            'Raise Support Ticket',
                            style: SupportTextStyles.button,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (isSearchResult)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: onClearFilters,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SupportColors.primary,
                      side: const BorderSide(
                        color: SupportColors.primary,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: SupportRadius.md,
                      ),
                    ),
                    icon: const Icon(
                      Icons.filter_alt_off_rounded,
                      size: 18,
                    ),
                    label: Text(
                      'Reset Search & Filters',
                      style: SupportTextStyles.subtitle.copyWith(
                        fontSize: 15,
                        color: SupportColors.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}