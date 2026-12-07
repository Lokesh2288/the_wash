import 'package:flutter/material.dart';

import 'package:the_wash/models/support_ticket_model.dart';
import '../../theme/support_theme.dart';
import '../../utils/support_extensions.dart';

class TicketActionBar extends StatelessWidget {
  const TicketActionBar({
    super.key,
    required this.ticket,
    this.onChat,
    this.onReply,
    this.onClose,
    this.onReopen,
    this.onRateSupport,
  });

  final SupportTicketModel ticket;

  final VoidCallback? onChat;
  final VoidCallback? onReply;
  final VoidCallback? onClose;
  final VoidCallback? onReopen;
  final VoidCallback? onRateSupport;

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[];

    switch (ticket.status) {
      case SupportTicketStatus.open:
      case SupportTicketStatus.assigned:
        actions.addAll([
          _PrimaryButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Chat',
            onPressed: onChat,
          ),
          _SecondaryButton(
            icon: Icons.cancel_outlined,
            label: 'Close Ticket',
            onPressed: onClose,
          ),
        ]);
        break;

      case SupportTicketStatus.inProgress:
        actions.add(
          _PrimaryButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Chat',
            onPressed: onChat,
          ),
        );
        break;

      case SupportTicketStatus.waitingForCustomer:
        actions.addAll([
          _PrimaryButton(
            icon: Icons.reply_rounded,
            label: 'Reply',
            onPressed: onReply,
          ),
          _SecondaryButton(
            icon: Icons.chat_outlined,
            label: 'Chat',
            onPressed: onChat,
          ),
        ]);
        break;

      case SupportTicketStatus.resolved:
        actions.addAll([
          _PrimaryButton(
            icon: Icons.star_outline_rounded,
            label: 'Rate Support',
            onPressed: onRateSupport,
          ),
          _SecondaryButton(
            icon: Icons.refresh_rounded,
            label: 'Reopen',
            onPressed: onReopen,
          ),
        ]);
        break;

      case SupportTicketStatus.closed:
        actions.add(
          _SecondaryButton(
            icon: Icons.refresh_rounded,
            label: 'Reopen Ticket',
            onPressed: onReopen,
          ),
        );
        break;
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: SupportShadows.card,
        ),
        child: Row(
          children: actions
              .map(
                (button) =>
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: button,
                  ),
                ),
          )
              .toList(),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: SupportColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: SupportRadius.md,
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: SupportColors.primary,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(
          color: SupportColors.primary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: SupportRadius.md,
        ),
      ),
    );
  }
}