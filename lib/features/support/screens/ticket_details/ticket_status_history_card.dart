import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import '../../theme/support_theme.dart';
import '../../utils/support_extensions.dart';

class TicketStatusHistoryCard extends StatelessWidget {
  const TicketStatusHistoryCard({
    super.key,
    required this.history,
  });

  final List<SupportStatusHistory> history;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
      ),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: SupportRadius.lg,
        boxShadow: SupportShadows.card,
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [

          //------------------------------------------------------------------
          // Title
          //------------------------------------------------------------------

          Row(
            children: [

              const Icon(
                Icons.timeline_rounded,
                color: SupportColors.primary,
              ),

              const SizedBox(width: 10),

              Text(
                "Ticket Timeline",
                style: SupportTextStyles.heading,
              ),
            ],
          ),

          const SizedBox(height: 24),

          if (history.isEmpty)

            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 24,
                ),
                child: Text(
                  "No status updates available.",
                  style: SupportTextStyles.body,
                ),
              ),
            )

          else
            Column(
              children: List.generate(
                history.length,
                    (index) {
                  final item = history[index];

                  return _HistoryTile(
                    history: item,
                    isLast:
                    index == history.length - 1,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.history,
    required this.isLast,
  });

  final SupportStatusHistory history;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = history.status.color;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [

          //------------------------------------------------------
          // Timeline
          //------------------------------------------------------

          Column(
            children: [

              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                ),
                child: Icon(
                  history.status.icon,
                  color: Colors.white,
                  size: 10,
                ),
              ),

              if (!isLast)

                Expanded(
                  child: Container(
                    width: 2,
                    color: color.withOpacity(.35),
                  ),
                ),
            ],
          ),

          const SizedBox(width: 16),

          //------------------------------------------------------
          // Content
          //------------------------------------------------------

          Expanded(
            child: Padding(
              padding:
              const EdgeInsets.only(
                bottom: 24,
              ),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [

                  Text(
                    history.status.title,
                    style:
                    SupportTextStyles.subtitle,
                  ),

                  const SizedBox(height: 4),

                  Text(
                    DateFormat(
                      "dd MMM yyyy • hh:mm a",
                    ).format(
                      history.changedAt.toDate(),
                    ),
                    style:
                    SupportTextStyles.caption,
                  ),

                  if (history.changedBy != null &&
                      history.changedBy!
                          .isNotEmpty) ...[

                    const SizedBox(height: 8),

                    Row(
                      children: [

                        const Icon(
                          Icons.person_outline,
                          size: 16,
                          color: SupportColors
                              .textSecondary,
                        ),

                        const SizedBox(width: 6),

                        Expanded(
                          child: Text(
                            "Updated by ${history.changedBy!}",
                            style:
                            SupportTextStyles
                                .body,
                          ),
                        ),
                      ],
                    ),
                  ],

                  if (history.note != null &&
                      history.note!
                          .isNotEmpty) ...[

                    const SizedBox(height: 10),

                    Container(
                      width: double.infinity,
                      padding:
                      const EdgeInsets.all(
                        12,
                      ),
                      decoration: BoxDecoration(
                        color: SupportColors
                            .background,
                        borderRadius:
                        SupportRadius.md,
                      ),
                      child: Text(
                        history.note!,
                        style:
                        SupportTextStyles.body,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}