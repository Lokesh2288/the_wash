import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../widgets/setting_toggle_tile.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({
    super.key,
  });

  Widget _sectionDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 16,
      endIndent: 16,
      color: Colors.grey.shade100,
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade500,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Colors.black,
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
                valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
              ),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>?;

          if (data == null) {
            return const Center(
              child: Text("No settings found"),
            );
          }

          // Safe data map parsing to avoid null pointers
          final channels = data['channels'] as Map<String, dynamic>? ?? {};
          final types = data['types'] as Map<String, dynamic>? ?? {};
          final preferences = data['preferences'] as Map<String, dynamic>? ??
              {};

          return ListView(
            padding: const EdgeInsets.only(
              left: 20,
              right: 20,
              bottom: 40,
            ),
            children: [

              /// HEADER
              const SizedBox(height: 8),
              const Text(
                "Notifications Settings",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Tell us the types of push notifications you would like to get on this device. You can change this at any time.",
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF6C757D),
                ),
              ),
              const SizedBox(height: 32),

              /// CHANNELS SECTION
              _buildSectionTitle("Notification Channels"),
              _buildSettingsCard(
                children: [
                  SettingToggleTile(
                    title: "Push Notifications",
                    subtitle: "Receive notifications inside app",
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
                  SettingToggleTile(
                    title: "WhatsApp Notifications",
                    subtitle: "Receive booking updates on WhatsApp",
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
                  SettingToggleTile(
                    title: "Email Notifications",
                    subtitle: "Receive updates on email",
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
              const SizedBox(height: 28),

              /// TYPES SECTION
              _buildSectionTitle("Notification Types"),
              _buildSettingsCard(
                children: [
                  SettingToggleTile(
                    title: "Booking Updates",
                    subtitle: "Booking confirmations and status updates",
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
                  SettingToggleTile(
                    title: "Service Reminders",
                    subtitle: "Upcoming cleaning reminders",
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
                  SettingToggleTile(
                    title: "Offers & Discounts",
                    subtitle: "Promo offers and discounts",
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
                  SettingToggleTile(
                    title: "Wallet Updates",
                    subtitle: "Referral rewards and cashback",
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
              const SizedBox(height: 28),

              /// PREFERENCES SECTION
              _buildSectionTitle("Preferences"),
              _buildSettingsCard(
                children: [
                  SettingToggleTile(
                    title: "Notification Sound",
                    subtitle: "Play sound for notifications",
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
                  SettingToggleTile(
                    title: "Vibration",
                    subtitle: "Vibrate when notification arrives",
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
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }
}