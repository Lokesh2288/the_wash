import 'package:flutter/material.dart';
import 'package:the_wash/models/support_ticket_model.dart';

class TicketActionsCard extends StatelessWidget {
  final SupportTicketModel ticket;
  final VoidCallback? onClose;
  final VoidCallback? onReopen;

  const TicketActionsCard({
    super.key,
    required this.ticket,
    this.onClose,
    this.onReopen,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!ticket.isClosed)
          _buildGradientButton(
            onPressed: onClose,
            icon: Icons.lock,
            label: "Close Ticket",
          ),
        if (ticket.isClosed)
          _buildGradientButton(
            onPressed: onReopen,
            icon: Icons.refresh,
            label: "Reopen Ticket",
          ),
      ],
    );
  }

  Widget _buildGradientButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFFF8A00),
              Color(0xFFFF5E00),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}