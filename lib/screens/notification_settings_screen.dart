import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/settings_service.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({
    super.key,
  });

  Widget _sectionDivider() {
    return const Divider(
      height: 1,
      thickness: 0.5,
      indent: 56,
      // Inset to align under text, past icon
      endIndent: 16,
      color: Color(0xFFF3F4F6),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 20),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF8E8E93),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  /// Modernized In-Line Toggle Switch with Icon & Premium Styling
  Widget _buildModernToggleTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
    Color iconBackgroundColor = const Color(0xFFF3F4F6),
    Color iconColor = const Color(0xFF1F2937),
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Leading Rounded Icon Badge
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackgroundColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 18,
                color: iconColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111827),
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Minimalist Adaptive Switch
            Transform.scale(
              scale: 0.85,
              child: Switch.adaptive(
                value: value,
                activeColor: Colors.white,
                activeTrackColor: const Color(0xFF424242),
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFE5E7EB),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Color(0xFF111827),
          ),
        ),
        title: const Text(
          "Notification Settings",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('settings')
            .doc(uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF111827)),
              ),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>?;

          if (data == null) {
            return const Center(
              child: Text(
                "No settings found",
                style: TextStyle(color: Color(0xFF6B7280)),
              ),
            );
          }

          final channels = data['channels'] as Map<String, dynamic>? ?? {};
          final types = data['types'] as Map<String, dynamic>? ?? {};
          final preferences = data['preferences'] as Map<String, dynamic>? ??
              {};

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
                child: Text(
                  "Choose how and when you want to stay updated regarding your bookings and offers.",
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),

              /// CHANNELS SECTION
              _buildSectionTitle("Notification Channels"),
              _buildSettingsCard(
                children: [
                  _buildModernToggleTile(
                    title: "Push Notifications",
                    subtitle: "Receive notifications inside app",
                    icon: Icons.notifications_none_rounded,
                    value: channels['push'] ?? true,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'channels.push',
                        value: value,
                      );
                    },
                  ),
                  _sectionDivider(),
                  _buildModernToggleTile(
                    title: "WhatsApp Updates",
                    subtitle: "Receive direct booking updates via WhatsApp",
                    icon: Icons.chat_outlined,
                    iconBackgroundColor: const Color(0xFFE8F5E9),
                    iconColor: const Color(0xFF2E7D32),
                    value: channels['whatsapp'] ?? false,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'channels.whatsapp',
                        value: value,
                      );
                    },
                  ),
                  _sectionDivider(),
                  _buildModernToggleTile(
                    title: "Email Notifications",
                    subtitle: "Receive invoices and statements via email",
                    icon: Icons.mail_outline_rounded,
                    value: channels['email'] ?? false,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'channels.email',
                        value: value,
                      );
                    },
                  ),
                ],
              ),

              /// TYPES SECTION
              _buildSectionTitle("Notification Types"),
              _buildSettingsCard(
                children: [
                  _buildModernToggleTile(
                    title: "Booking Updates",
                    subtitle: "Real-time updates on your bookings",
                    icon: Icons.calendar_today_rounded,
                    value: types['bookingUpdates'] ?? true,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'types.bookingUpdates',
                        value: value,
                      );
                    },
                  ),
                  _sectionDivider(),
                  _buildModernToggleTile(
                    title: "Service Reminders",
                    subtitle: "Timely check-ins for upcoming cleanings",
                    icon: Icons.alarm_rounded,
                    value: types['serviceReminders'] ?? true,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'types.serviceReminders',
                        value: value,
                      );
                    },
                  ),
                  _sectionDivider(),
                  _buildModernToggleTile(
                    title: "Offers & Discounts",
                    subtitle: "Exclusive sales, promos, and tailored deals",
                    icon: Icons.local_offer_outlined,
                    iconBackgroundColor: const Color(0xFFFFF3E0),
                    iconColor: const Color(0xFFE65100),
                    value: types['offers'] ?? true,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'types.offers',
                        value: value,
                      );
                    },
                  ),
                  _sectionDivider(),
                  _buildModernToggleTile(
                    title: "Wallet Updates",
                    subtitle: "Track cashback, refunds, and referral rewards",
                    icon: Icons.account_balance_wallet_outlined,
                    value: types['walletUpdates'] ?? true,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'types.walletUpdates',
                        value: value,
                      );
                    },
                  ),
                ],
              ),

              /// PREFERENCES SECTION
              _buildSectionTitle("Preferences"),
              _buildSettingsCard(
                children: [
                  _buildModernToggleTile(
                    title: "Alert Sound",
                    subtitle: "Play sound for arriving alerts",
                    icon: Icons.volume_up_outlined,
                    value: preferences['sound'] ?? true,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'preferences.sound',
                        value: value,
                      );
                    },
                  ),
                  _sectionDivider(),
                  _buildModernToggleTile(
                    title: "Haptic Vibration",
                    subtitle: "Vibrate device for incoming updates",
                    icon: Icons.vibration_rounded,
                    value: preferences['vibration'] ?? true,
                    onChanged: (value) {
                      SettingsService.updateSetting(
                        uid: uid,
                        path: 'preferences.vibration',
                        value: value,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }
}