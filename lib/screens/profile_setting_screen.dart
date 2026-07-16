import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import 'address_list_screen.dart';
import 'login_screen.dart';
import 'my_bookings_screen.dart';
import 'transaction_history.dart';
import 'notification_settings_screen.dart';
import 'service_reminders_screen.dart';
import 'refer_and_earn_screen.dart';
import 'update_user_info_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  User? get user => FirebaseAuth.instance.currentUser;
  String _appVersion = "1.0.0";

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    setState(() {
      _appVersion = "${info.version} (${info.buildNumber})";
    });
  }

  Future<Map<String, dynamic>?> _getUserData() async {
    if (user == null) return null;
    final ref = FirebaseFirestore.instance.collection("users").doc(user!.uid);
    try {
      final cached = await ref.get(const GetOptions(source: Source.cache));
      if (cached.exists) return cached.data();
    } catch (_) {}
    final server = await ref.get(const GetOptions(source: Source.server));
    return server.data();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 120.0,
            pinned: true,
            elevation: 0,
            backgroundColor: const Color(0xFFF8F9FB),
            flexibleSpace: const FlexibleSpaceBar(
              centerTitle: true,
              title: Text(
                "Profile Settings",
                style: const TextStyle(
                  color: Color(0xFF2D2D2D),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: FutureBuilder<Map<String, dynamic>?>(
              future: _getUserData(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(height: 200,
                      child: Center(child: CircularProgressIndicator(
                          color: Color(0xFFFF8A00))));
                }

                final userData = snapshot.data;
                final name = userData?['name'] ?? userData?['phone'];
                final email = userData?['email'] ?? 'Welcome back!';
                final profileImage = userData?['profileImage'] ?? '';
                final referralCode = userData?['referralCode'] ?? '';
                final referralCount = userData?['referralCount'] ?? 0;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildUserHeader(name, email, profileImage),
                      const SizedBox(height: 25),
                      if (referralCode.isNotEmpty) ...[
                        _buildReferralCard(referralCode, referralCount),
                        const SizedBox(height: 25),
                      ],
                      _sectionTitle("Account"),
                      _settingsGroup([
                        _settingsTile(
                            Icons.person_outline_rounded, "Personal Info", () =>
                            _navigateTo(const UpdateUserInfoScreen())),
                        _settingsTile(
                            Icons.location_on_outlined, "Saved Addresses", () =>
                            _navigateTo(const AddressListScreen())),
                        _settingsTile(
                            Icons.assignment_outlined, "Booking History", () =>
                            _navigateTo(const MyBookingsScreen())),
                        _settingsTile(
                            Icons.receipt_long_outlined,
                            "Transaction History", () =>
                            _navigateTo(const TransactionHistoryPage())),
                        _settingsTile(
                            Icons.notifications_outlined,
                            "Notifications Setting", () =>
                            _navigateTo(const NotificationSettingsScreen())),
                        _settingsTile(
                            Icons.notifications_active_outlined,
                            "Service Reminders", () =>
                            _navigateTo(const ServiceRemindersScreen())),
                      ]),
                      const SizedBox(height: 25),
                      _sectionTitle("Preferences"),
                      _settingsGroup([
                        _settingsTile(
                            Icons.card_giftcard_rounded,
                            "Refer & Earn Dashboard",
                                () {
                              if (userData?['referralCode'] != null) {
                                _navigateTo(ReferAndEarnScreen(
                                    referralCode: userData!['referralCode']));
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text(
                                        "Referral details loading..."))
                                );
                              }
                            }
                        ),
                        _settingsTile(
                            Icons.translate_rounded, "Language", () {}),
                        _settingsTile(
                            Icons.star_outline_rounded, "Rate the App", () {}),
                        _settingsTile(
                            Icons.share_outlined, "Tell a Friend", () {
                          Share.share(
                              "Check out The Wash for your cleaning needs!");
                        }),
                      ]),
                      const SizedBox(height: 40),
                      _buildDangerZone(),
                      const SizedBox(height: 20),
                      Center(
                          child: Text("Version $_appVersion", style: TextStyle(
                              color: Colors.grey.shade400, fontSize: 13))),
                      const SizedBox(height: 40),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- UI HELPER METHODS ---

  Widget _buildUserHeader(String name,
      String email,
      String? profileImage,) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [

          // PROFILE IMAGE
          CircleAvatar(
            radius: 30,
            backgroundColor: const Color(0xFFFF8A00).withOpacity(0.1),

            backgroundImage:
            profileImage != null &&
                profileImage.isNotEmpty
                ? NetworkImage(profileImage)
                : null,

            child:
            profileImage == null ||
                profileImage.isEmpty
                ? Text(
              name.isNotEmpty
                  ? name[0].toUpperCase()
                  : "U",
              style: const TextStyle(
                fontSize: 24,
                color: Color(0xFFFF8A00),
                fontWeight: FontWeight.bold,
              ),
            )
                : null,
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  email,
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            onPressed: _showLogoutDialog,
            icon: const Icon(
              Icons.logout_rounded,
              color: Colors.redAccent,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildReferralCard(String code, int count) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, // White background
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Refer & Earn",
                    style: TextStyle(
                      color: Colors.grey.shade900,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Get ₹50 for every friend who signs up\nand uses your code.",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),

              // Optional referral count badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      "$count",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFF8A00),
                      ),
                    ),
                    const Text(
                      "Referrals",
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: DottedBorder(
              color: Colors.orange.shade200,
              strokeWidth: 2,
              dashPattern: const [8, 4],
              borderType: BorderType.RRect,
              radius: const Radius.circular(20),
              padding: const EdgeInsets.all(2),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "YOUR REFERRAL CODE",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            code, // Fixed from widget.referralCode
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              color: Color(0xFFFF8A00),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 12),

                    ElevatedButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: code),
                        );

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Code copied to clipboard!"),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                      ),
                      label: const Text("COPY"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFF3E0),
                        foregroundColor: const Color(0xFFFF8A00),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(title.toUpperCase(), style: TextStyle(fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade500,
          letterSpacing: 1.2)),
    );
  }

  Widget _settingsGroup(List<Widget> tiles) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03),
              blurRadius: 15,
              offset: const Offset(0, 5))
        ],
      ),
      child: Column(children: tiles),
    );
  }

  Widget _settingsTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: const Color(0xFFF8F9FB),
            borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: Colors.black87, size: 20),
      ),
      title: Text(title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
      trailing: const Icon(
          Icons.chevron_right_rounded, color: Colors.grey, size: 20),
      onTap: onTap,
    );
  }

  Widget _buildDangerZone() {
    return Center(
      child: TextButton(
        onPressed: _showDeleteAccountDialog,
        child: Text("Delete Account", style: TextStyle(
            color: Colors.red.shade300, fontWeight: FontWeight.w500)),
      ),
    );
  }

  void _navigateTo(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  // --- DIALOGS ---

  void _showLogoutDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (_) =>
          PopScope(
            canPop: false,
            child: Stack(
              children: [

                /// 🔹 BLUR BACKGROUND
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.25),
                  ),
                ),

                /// 🔹 CENTER DIALOG
                Center(
                  child: Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.symmetric(horizontal: 35),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 25, vertical: 30),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [

                          /// 🔹 IMAGE
                          Image.asset(
                            "assets/images/logout.png", // add illustration here
                            height: 120,
                          ),

                          const SizedBox(height: 15),

                          /// TITLE
                          const Text(
                            "We’ll miss being of service!",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 8),

                          /// SUBTITLE
                          const Text(
                            "Are You Sure You Want\n to Logout ?",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                              height: 1.5,
                            ),
                          ),

                          const SizedBox(height: 25),

                          /// BUTTON ROW
                          Row(
                            children: [

                              /// CANCEL
                              Expanded(
                                child: Container(
                                  height: 42,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: const Color(0xFFFF8A00),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: TextButton(
                                    onPressed: () {
                                      Navigator.of(context, rootNavigator: true)
                                          .pop();
                                    },
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: const Text(
                                      "Stay Logged In",
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: Color(0xFFFF8A00),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 10),

                              /// LOGOUT BUTTON
                              Expanded(
                                child: SizedBox(
                                  height: 42,
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      HapticFeedback.mediumImpact();

                                      await FirebaseAuth.instance.signOut();

                                      Navigator
                                          .of(context, rootNavigator: true)
                                          .pop();

                                      ScaffoldMessenger
                                          .of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              "Logged out successfully"),
                                          behavior: SnackBarBehavior.floating,
                                          duration: Duration(seconds: 2),
                                        ),
                                      );

                                      Navigator.of(context).pushAndRemoveUntil(
                                        MaterialPageRoute(
                                          builder: (_) => const LoginScreen(),
                                        ),
                                            (route) => false,
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      elevation: 0,
                                      backgroundColor: Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                    ),
                                    child: Ink(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFF8A00),
                                            Color(0xFFFF5E00),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          "Yes, Logout",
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
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (_) =>
          PopScope(
            canPop: false,
            child: Stack(
              children: [

                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.25),
                  ),
                ),

                Center(
                  child: Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding:
                    const EdgeInsets.symmetric(horizontal: 30),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 25, vertical: 30),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [

                          const Icon(Icons.warning_rounded,
                              size: 80, color: Colors.red),

                          const SizedBox(height: 20),

                          const Text(
                            "Delete Account?",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 12),

                          const Text(
                            "This action is permanent and cannot be undone.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),

                          const SizedBox(height: 25),

                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () async {
                                try {
                                  HapticFeedback.heavyImpact();

                                  final currentUser =
                                      FirebaseAuth
                                          .instance.currentUser;

                                  if (currentUser != null) {

                                    /// Delete Firestore data
                                    await FirebaseFirestore
                                        .instance
                                        .collection("users")
                                        .doc(currentUser.uid)
                                        .delete();

                                    /// Delete Auth account
                                    await currentUser.delete();
                                  }

                                  if (mounted) {
                                    Navigator.of(context,
                                        rootNavigator: true)
                                        .pushAndRemoveUntil(
                                      MaterialPageRoute(
                                          builder: (_) =>
                                          const LoginScreen()),
                                          (route) => false,
                                    );
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            "Re-authentication required."),
                                      ),
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(30),
                                ),
                                elevation: 0,
                                backgroundColor:
                                Colors.transparent,
                              ),
                              child: Ink(
                                decoration: BoxDecoration(
                                  borderRadius:
                                  BorderRadius.circular(30),
                                  gradient:
                                  const LinearGradient(
                                    colors: [
                                      Color(0xFFE53935),
                                      Color(0xFFB71C1C),
                                    ],
                                  ),
                                ),
                                child: const Center(
                                  child: Text(
                                    "Delete Permanently",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight:
                                      FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: const Text(
                              "Cancel",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  void _showCustomDialog({
    required String title,
    required String subtitle,
    required String confirmText,
    required VoidCallback onConfirm,
    bool isDangerous = false,
  }) {
    showDialog(
      context: context,
      builder: (_) =>
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Dialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text(subtitle, textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 25),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Cancel", style: TextStyle(
                                color: Colors.grey)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: onConfirm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDangerous
                                  ? Colors.red
                                  : const Color(0xFFFF8A00),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: Text(confirmText, style: const TextStyle(
                                color: Colors.white)),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),
    );
  }
}