import 'package:flutter/material.dart';
import 'package:the_wash/models/support_ticket_model.dart';

class TicketStatusTimeline extends StatelessWidget {
  final SupportTicketStatus currentStatus;

  const TicketStatusTimeline({
    super.key,
    required this.currentStatus,
  });

  static const Color _primary = Color(0xFFFF8A00);

  @override
  Widget build(BuildContext context) {
    final steps = [
      _TimelineStep(
        status: SupportTicketStatus.open,
        title: 'Ticket Created',
        subtitle: 'Your support request has been received.',
        icon: Icons.confirmation_number_rounded,
      ),
      _TimelineStep(
        status: SupportTicketStatus.assigned,
        title: 'Assigned',
        subtitle: 'A support representative has been assigned.',
        icon: Icons.assignment_ind_rounded,
      ),
      _TimelineStep(
        status: SupportTicketStatus.inProgress,
        title: 'In Progress',
        subtitle: 'Your issue is being investigated.',
        icon: Icons.build_circle_outlined,
      ),
      _TimelineStep(
        status: SupportTicketStatus.waitingForCustomer,
        title: 'Waiting for You',
        subtitle: 'Additional information is required.',
        icon: Icons.mark_chat_unread_rounded,
      ),
      _TimelineStep(
        status: SupportTicketStatus.resolved,
        title: 'Resolved',
        subtitle: 'Your issue has been resolved.',
        icon: Icons.verified_rounded,
      ),
      _TimelineStep(
        status: SupportTicketStatus.closed,
        title: 'Closed',
        subtitle: 'Ticket has been closed.',
        icon: Icons.check_circle_rounded,
      ),
    ];

    final currentIndex =
    steps.indexWhere((e) => e.status == currentStatus);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: List.generate(
            steps.length,
                (index) {
              final step = steps[index];

              final completed = index < currentIndex;
              final current = index == currentIndex;

              return _TimelineTile(
                step: step,
                completed: completed,
                current: current,
                isLast: index == steps.length - 1,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  final _TimelineStep step;
  final bool completed;
  final bool current;
  final bool isLast;

  const _TimelineTile({
    required this.step,
    required this.completed,
    required this.current,
    required this.isLast,
  });

  static const Color _primary = Color(0xFFFF8A00);

  @override
  Widget build(BuildContext context) {
    final active = completed || current;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Column(
            children: [

              AnimatedContainer(
                duration:
                const Duration(milliseconds: 250),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: active
                      ? _primary
                      : Colors.grey.shade200,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  completed
                      ? Icons.check
                      : step.icon,
                  color: active
                      ? Colors.white
                      : Colors.grey,
                  size: 20,
                ),
              ),

              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin:
                    const EdgeInsets.symmetric(
                      vertical: 4,
                    ),
                    color: active
                        ? _primary
                        : Colors.grey.shade300,
                  ),
                ),
            ],
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Padding(
              padding:
              const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [

                  Text(
                    step.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: active
                          ? Colors.black87
                          : Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    step.subtitle,
                    style: TextStyle(
                      color: active
                          ? Colors.black54
                          : Colors.grey,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStep {
  final SupportTicketStatus status;
  final String title;
  final String subtitle;
  final IconData icon;

  const _TimelineStep({
    required this.status,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}
