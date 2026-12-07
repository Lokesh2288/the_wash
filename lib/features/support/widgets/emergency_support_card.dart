import 'package:flutter/material.dart';

class EmergencySupportCard extends StatelessWidget {
  final VoidCallback onContactPressed;
  final bool isSupportOnline;
  final String buttonText;

  const EmergencySupportCard({
    super.key,
    required this.onContactPressed,
    this.isSupportOnline = true,
    this.buttonText = 'Contact Support',
  });

  static const _primaryColor = Color(0xFFFF8A00);
  static const _secondaryColor = Color(0xFFFF5E00);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _primaryColor,
            _secondaryColor,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withOpacity(.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -20,
            child: Icon(
              Icons.support_agent_rounded,
              size: 140,
              color: Colors.white.withOpacity(.08),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.priority_high_rounded,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(width: 12),

                    const Expanded(
                      child: Text(
                        'Need Immediate Help?',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                const Text(
                  'If you are facing any urgent issue, our support team is ready to assist you.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 20),

                _IssueTile(
                  icon: Icons.person_off_rounded,
                  text: "Technician didn't arrive",
                ),

                const SizedBox(height: 10),

                _IssueTile(
                  icon: Icons.payments_rounded,
                  text: "Payment deducted but booking failed",
                ),

                const SizedBox(height: 10),

                _IssueTile(
                  icon: Icons.cancel_schedule_send_rounded,
                  text: "Booking cancelled unexpectedly",
                ),

                const SizedBox(height: 10),

                _IssueTile(
                  icon: Icons.report_problem_rounded,
                  text: "Any urgent service issue",
                ),

                const SizedBox(height: 24),

                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: isSupportOnline
                            ? Colors.greenAccent
                            : Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(width: 8),

                    Text(
                      isSupportOnline
                          ? "Support team is online"
                          : "Support team is currently offline",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: onContactPressed,
                    icon: const Icon(Icons.call_rounded),
                    label: Text(buttonText),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _primaryColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IssueTile extends StatelessWidget {
  final IconData icon;
  final String text;

  const _IssueTile({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: Colors.white,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}