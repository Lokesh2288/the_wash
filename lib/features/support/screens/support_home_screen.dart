import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:the_wash/models/support_settings_model.dart';
import 'package:the_wash/providers/support_settings_provider.dart';

import 'package:the_wash/widgets/support_home_heade_widget.dart';

import 'package:the_wash/features/support/screens/create_ticket/create_ticket_screen.dart';
import 'package:the_wash/features/support/screens/faq_screen.dart';
import 'package:the_wash/features/support/screens/my_tickets/my_tickets_screen.dart';

class SupportHomeScreen extends ConsumerWidget {
  const SupportHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final settingsAsync = ref.watch(
      supportSettingsProvider,
    );

    return settingsAsync.when(
      loading: () =>
      const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) =>
          Scaffold(
            appBar: AppBar(
              title: const Text("Support Center"),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      data: (settings) {
        final actions = <_SupportAction>[
          if (settings.callEnabled)
            const _SupportAction(
              Icons.call_outlined,
              'Call Us',
              Color(0xFFE8F5E9),
              Color(0xFF2E7D32),
            ),
          if (settings.whatsappEnabled)
            const _SupportAction(
              Icons.chat_bubble_outline_rounded,
              'WhatsApp',
              Color(0xFFE0F2FE),
              Color(0xFF0284C7),
            ),
          if (settings.emailEnabled)
            const _SupportAction(
              Icons.email_outlined,
              'Email',
              Color(0xFFF3E8FF),
              Color(0xFF7E22CE),
            ),
          if (settings.faqEnabled)
            const _SupportAction(
              Icons.quiz_outlined,
              'FAQs',
              Color(0xFFFFF3E0),
              Color(0xFFFF5E00),
            ),
          if (settings.ticketEnabled)
            const _SupportAction(
              Icons.confirmation_number_outlined,
              'Raise Ticket',
              Color(0xFFFFF3E0),
              Color(0xFFFF5E00),
            ),
          const _SupportAction(
            Icons.folder_open_rounded,
            'My Tickets',
            Color(0xFFF1F5F9),
            Color(0xFF475569),
          ),
        ];

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: AppBar(
            backgroundColor: const Color(0xFFFFFFFF),
            elevation: 0,
            centerTitle: true,
            scrolledUnderElevation: 0,
            title: const Text(
              'Support Center',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1F2937),
                letterSpacing: -0.4,
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Modern Hero Header
              ModernNudeCard(
                tag: settings.isSupportOnline
                    ? "Support Online"
                    : "Support Offline",
                isTagActive: settings.isSupportOnline,
                title: settings.supportTitle,
                description: settings.supportDescription,
                // extraContent: Row(
                //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                //   children: const [
                //     Text(
                //       'Date: 24 Oct 2026',
                //       style: TextStyle(color: Color(0xFF7A7571), fontSize: 12),
                //     ),
                //     Icon(Icons.arrow_forward_ios_rounded, size: 14,
                //         color: Color(0xFF7A7571)),
                //   ],
                // ),
              ),

              const SizedBox(height: 16),

              // Working Hours Section
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.schedule_rounded,
                          color: const Color(0xFF424242),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Working Hours",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "${settings.workingHours} • ${settings
                                  .responseTime}",
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Quick Actions Title
              Text(
                "Quick Actions",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 12),

              // Grid Actions
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: actions.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.35,
                ),
                itemBuilder: (context, index) {
                  final item = actions[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 10))
                      ],
                      border: Border.all(
                        color: Colors.grey.shade200,
                        width: 1,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () async {
                          switch (item.title) {
                            case 'Call Us':
                              await _launchPhone(settings.phone);
                              break;

                            case 'WhatsApp':
                              await _launchWhatsApp(settings.whatsapp);
                              break;

                            case 'Email':
                              await _launchEmail(settings.email);
                              break;

                            case 'FAQs':
                              if (!context.mounted) return;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const FaqScreen(),
                                ),
                              );
                              break;

                            case 'Raise Ticket':
                              if (!context.mounted) return;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const CreateTicketScreen(),
                                ),
                              );
                              break;

                            case 'My Tickets':
                              if (!context.mounted) return;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MyTicketsScreen(),
                                ),
                              );
                              break;
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: item.bgColor,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  item.icon,
                                  size: 20,
                                  color: item.iconColor,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Emergency Contact Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 10))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: Colors.red.shade600,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          "Need Immediate Help?",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "If your technician hasn't arrived or you have an urgent payment issue, reach out directly.",
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () async {
                          if (settings.callEnabled) {
                            await _launchPhone(settings.phone);
                            return;
                          }

                          if (settings.whatsappEnabled) {
                            await _launchWhatsApp(settings.whatsapp);
                            return;
                          }

                          if (settings.emailEnabled) {
                            await _launchEmail(settings.email);
                            return;
                          }
                        },
                        child: Ink(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFF8A00),
                                Color(0xFFFF5E00),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Center(
                            child: Text(
                              "Contact Support Now",
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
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
      },
    );
  }

  Future<void> _launchPhone(String phone) async {
    if (phone.isEmpty) return;

    final uri = Uri(
      scheme: 'tel',
      path: phone,
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _launchEmail(String email) async {
    if (email.isEmpty) return;

    final uri = Uri(
      scheme: 'mailto',
      path: email,
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _launchWhatsApp(String phone) async {
    if (phone.isEmpty) return;

    final uri = Uri.parse(
      "https://wa.me/$phone",
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    }
  }
}

class _SupportAction {
  final IconData icon;
  final String title;
  final Color bgColor;
  final Color iconColor;

  const _SupportAction(this.icon, this.title, this.bgColor, this.iconColor);
}