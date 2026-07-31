import 'package:flutter/material.dart';

import 'package:the_wash/models/support_settings_model.dart';

class SupportHeader extends StatelessWidget {
  final SupportSettingsModel settings;

  const SupportHeader({
    super.key,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFFFF8A00);
    const secondary = Color(0xFFFF5E00);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary,
            secondary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// ----------------------------
          /// Online Status
          /// ----------------------------

          Row(
            children: [

              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: settings.isSupportOnline
                      ? Colors.greenAccent
                      : Colors.redAccent,
                  shape: BoxShape.circle,
                ),
              ),

              const SizedBox(width: 8),

              Text(
                settings.isSupportOnline
                    ? "Support Online"
                    : "Support Offline",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const Spacer(),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.18),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [

                    const Icon(
                      Icons.schedule,
                      color: Colors.white,
                      size: 15,
                    ),

                    const SizedBox(width: 5),

                    Text(
                      settings.workingHours,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          /// ----------------------------
          /// Illustration + Text
          /// ----------------------------

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Container(
                height: 72,
                width: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  size: 42,
                  color: Colors.white,
                ),
              ),

              const SizedBox(width: 18),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [

                    Text(
                      settings.supportTitle,
                      style: const TextStyle(
                        fontSize: 28,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      settings.supportDescription,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 26),

          /// ----------------------------
          /// Bottom Information
          /// ----------------------------

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.15),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [

                const Icon(
                  Icons.flash_on_rounded,
                  color: Colors.amber,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [

                      const Text(
                        "Average Response Time",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        settings.responseTime,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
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