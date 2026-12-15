import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/settings_service.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({
    super.key,
  });

  static const Color _primaryOrange = Color(0xFFFF5500);
  static const Color _primaryOrangeSoft = Color(0xFFFFF2EC);
  static const Color _bgSurface = Color(0xFFF8F9FA);
  static const Color _inkDark = Color(0xFF1C1C1C);
  static const Color _mutedText = Color(0xFF696969);
  static const Color _borderColor = Color(0xFFE5E7EB);

  Widget _sectionDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 62,
      endIndent: 16,
      color: _borderColor,
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 4,
        bottom: 8,
        top: 20,
      ),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: _mutedText,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({
    required List<Widget> children,
  }) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _borderColor,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildModernToggleTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
    Color iconBackgroundColor = _bgSurface,
    Color iconColor = _inkDark,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: value &&
                      iconBackgroundColor == _bgSurface
                      ? _primaryOrangeSoft
                      : iconBackgroundColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: value &&
                        iconBackgroundColor == _bgSurface
                        ? _primaryOrange.withValues(alpha: 0.25)
                        : _borderColor,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: value && iconColor == _inkDark
                      ? _primaryOrange
                      : iconColor,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: _inkDark,
                        letterSpacing: -0.2,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: _mutedText,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              Transform.scale(
                scale: 0.85,
                child: Switch.adaptive(
                  value: value,
                  activeColor: Colors.white,
                  activeTrackColor: _primaryOrange,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: _borderColor,
                  materialTapTargetSize:
                  MaterialTapTargetSize.shrinkWrap,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _addDividers(List<Widget> tiles) {
    final result = <Widget>[];

    for (int i = 0; i < tiles.length; i++) {
      result.add(tiles[i]);

      if (i < tiles.length - 1) {
        result.add(_sectionDivider());
      }
    }

    return result;
  }

  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        valueColor: AlwaysStoppedAnimation<Color>(
          _primaryOrange,
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _mutedText,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationContent({
    required String uid,
    required Map<String, dynamic> adminSettings,
    required Map<String, dynamic> userSettings,
  }) {
    final channels =
    Map<String, dynamic>.from(
      userSettings['channels'] ?? {},
    );

    final types =
    Map<String, dynamic>.from(
      userSettings['types'] ?? {},
    );

    final preferences =
    Map<String, dynamic>.from(
      userSettings['preferences'] ?? {},
    );

    // ADMIN CONFIGURATION

    final showPush =
        adminSettings['pushEnabled'] == true;

    final showEmail =
        adminSettings['emailEnabled'] == true;

    final showSms =
        adminSettings['smsEnabled'] == true;

    final showBookingUpdates =
        adminSettings['bookingUpdates'] == true;

    final showServiceReminders =
        adminSettings['serviceReminders'] == true;

    final showOffers =
        adminSettings['offers'] == true;

    // CHANNELS

    final channelTiles = <Widget>[];

    if (showPush) {
      channelTiles.add(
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
      );
    }

    if (showEmail) {
      channelTiles.add(
        _buildModernToggleTile(
          title: "Email Notifications",
          subtitle: "Receive invoices and updates via email",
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
      );
    }

    if (showSms) {
      channelTiles.add(
        _buildModernToggleTile(
          title: "SMS Notifications",
          subtitle: "Receive important updates through SMS",
          icon: Icons.sms_outlined,
          value: channels['sms'] ?? false,
          onChanged: (value) {
            SettingsService.updateSetting(
              uid: uid,
              path: 'channels.sms',
              value: value,
            );
          },
        ),
      );
    }

    // NOTIFICATION TYPES

    final typeTiles = <Widget>[];

    if (showBookingUpdates) {
      typeTiles.add(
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
      );
    }

    if (showServiceReminders) {
      typeTiles.add(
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
      );
    }

    if (showOffers) {
      typeTiles.add(
        _buildModernToggleTile(
          title: "Offers & Discounts",
          subtitle: "Exclusive sales, promos, and tailored deals",
          icon: Icons.local_offer_outlined,
          iconBackgroundColor: _primaryOrangeSoft,
          iconColor: _primaryOrange,
          value: types['offers'] ?? true,
          onChanged: (value) {
            SettingsService.updateSetting(
              uid: uid,
              path: 'types.offers',
              value: value,
            );
          },
        ),
      );
    }

    // PREFERENCES

    final preferenceTiles = [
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
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      children: [
        const Padding(
          padding: EdgeInsets.only(
            left: 4,
            bottom: 4,
            top: 4,
          ),
          child: Text(
            "Choose how and when you want to stay updated regarding your bookings and offers.",
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: _mutedText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        // NOTIFICATION CHANNELS

        if (channelTiles.isNotEmpty) ...[
          _buildSectionTitle("Notification Channels"),
          _buildSettingsCard(
            children: _addDividers(channelTiles),
          ),
        ],

        // NOTIFICATION TYPES

        if (typeTiles.isNotEmpty) ...[
          _buildSectionTitle("Notification Types"),
          _buildSettingsCard(
            children: _addDividers(typeTiles),
          ),
        ],

        // PREFERENCES

        _buildSectionTitle("Preferences"),
        _buildSettingsCard(
          children: _addDividers(preferenceTiles),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text("Please login to continue."),
        ),
      );
    }

    final uid = user.uid;

    final firestore = FirebaseFirestore.instance;

    return Scaffold(
      backgroundColor: _bgSurface,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.white,
        centerTitle: true,

        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: _inkDark,
          ),
        ),

        title: const Text(
          "Notification Settings",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: _inkDark,
            letterSpacing: -0.2,
          ),
        ),

        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: _borderColor,
          ),
        ),
      ),

      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        // ADMIN GLOBAL CONFIGURATION
        stream: firestore
            .collection('settings')
            .doc('notifications')
            .snapshots(),

        builder: (context, adminSnapshot) {
          if (adminSnapshot.hasError) {
            return _buildError(
              "Unable to load notification configuration.",
            );
          }

          if (!adminSnapshot.hasData) {
            return _buildLoading();
          }

          final adminData = adminSnapshot.data!.data();

          if (adminData == null) {
            return _buildError(
              "Notification configuration not found.",
            );
          }

          // CUSTOMER PERSONAL PREFERENCES

          return StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
            stream: firestore
                .collection('settings')
                .doc(uid)
                .snapshots(),

            builder: (context, userSnapshot) {
              if (userSnapshot.hasError) {
                return _buildError(
                  "Unable to load your notification preferences.",
                );
              }

              if (!userSnapshot.hasData) {
                return _buildLoading();
              }

              final userData = userSnapshot.data!.data();

              if (userData == null) {
                return _buildError(
                  "Your notification preferences are not configured.",
                );
              }

              return _buildNotificationContent(
                uid: uid,
                adminSettings: adminData,
                userSettings: userData,
              );
            },
          );
        },
      ),
    );
  }
}