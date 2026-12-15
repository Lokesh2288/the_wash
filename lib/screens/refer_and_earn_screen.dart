import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:confetti/confetti.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timeago/timeago.dart' as timeago;

class ReferAndEarnScreen extends StatefulWidget {
  final String referralCode;

  const ReferAndEarnScreen({
    super.key,
    required this.referralCode,
  });

  @override
  State<ReferAndEarnScreen> createState() => _ReferAndEarnScreenState();
}

class _ReferAndEarnScreenState extends State<ReferAndEarnScreen> {
  late ConfettiController confettiController;

  int totalEarned = 0;
  int totalReferrals = 0;
  int referralGoal = 5;
  bool isCopied = false;

  // Brand Palette (Modern Consumer App Aesthetic)
  static const Color _primaryOrange = Color(
      0xFFFC8019); // Swiggy-inspired vibrant orange
  static const Color _deepAccent = Color(
      0xFFE23744); // Zomato-inspired crimson accent
  static const Color _darkSurface = Color(0xFF1C1C24);
  static const Color _darkSurfaceEnd = Color(0xFF2B2B36);
  static const Color _canvasBg = Color(0xFFF4F5F8);
  static const Color _textPrimary = Color(0xFF18181B);
  static const Color _textSecondary = Color(0xFF71717A);

  @override
  void initState() {
    super.initState();
    confettiController =
        ConfettiController(duration: const Duration(seconds: 2));
    loadReferralStats();
  }

  @override
  void dispose() {
    confettiController.dispose();
    super.dispose();
  }

  Future<String> createReferralLink(String code) async {
    return "https://thewash.app/ref?code=$code";
  }

  Future<void> loadReferralStats() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .get();

      if (!doc.exists || !mounted) return;

      final data = doc.data() ?? {};

      final referrals =
          (data["referralCount"] as num?)?.toInt() ?? 0;

      final earnings =
          (data["walletBalance"] as num?)?.toInt() ?? 0;

      setState(() {
        totalReferrals = referrals;
        totalEarned = earnings;
      });
    } catch (e, stackTrace) {
      debugPrint("Referral stats error: $e");
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _handleCopy() {
    HapticFeedback.mediumImpact();
    Clipboard.setData(ClipboardData(text: widget.referralCode));
    setState(() => isCopied = true);

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text(
              "Referral code copied to clipboard!",
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        duration: const Duration(seconds: 2),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => isCopied = false);
    });
  }

  Future<void> _triggerShare() async {
    HapticFeedback.mediumImpact();
    confettiController.play();
    final link = await createReferralLink(widget.referralCode);
    await Share.share(
      "Get ₹20 instant wallet cash on The Wash! 🧺✨\nUse my invite code *${widget
          .referralCode}* when you sign up:\n$link",
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvasBg,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Hero Header + Overlapping Ticket Card
                _buildHeroWithOverlappingTicket(context),

                // 2. Main Scrollable Sections
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildEarningsSummaryCard(),
                      const SizedBox(height: 16),
                      _buildMilestoneCard(),
                      const SizedBox(height: 16),
                      _buildHowItWorksCard(),
                      const SizedBox(height: 16),
                      _buildActivityHistory(),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 3. Floating Top App Bar Back Button
          Positioned(
            top: MediaQuery
                .of(context)
                .padding
                .top + 8,
            left: 16,
            child: Material(
              color: Colors.white.withOpacity(0.12),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // 4. Confetti Overlay
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: confettiController,
              blastDirection: pi / 2,
              maxBlastForce: 14,
              minBlastForce: 5,
              emissionFrequency: 0.05,
              numberOfParticles: 22,
              gravity: 0.15,
            ),
          ),

          // 5. Sticky Bottom Action Dock
          _buildBottomShareDock(),
        ],
      ),
    );
  }

  Widget _buildHeroWithOverlappingTicket(BuildContext context) {
    final topPadding = MediaQuery
        .of(context)
        .padding
        .top;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Dark Curved Backdrop
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(20, topPadding + 56, 20, 95),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_darkSurface, _darkSurfaceEnd],
            ),
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(32),
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Subtle ambient glow circle behind Lottie
              Positioned(
                right: -10,
                top: -10,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _primaryOrange.withOpacity(0.28),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Gift Animation
              Positioned(
                right: -14,
                top: 0,
                child: Lottie.asset(
                  'assets/animations/gift.json',
                  height: 145,
                  fit: BoxFit.contain,
                ),
              ),

              // Headline Copy
              Padding(
                padding: const EdgeInsets.only(right: 125),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Promo Pill Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_primaryOrange, _deepAccent],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bolt_rounded,
                              color: Colors.white, size: 13),
                          SizedBox(width: 4),
                          Text(
                            "EARN ₹50 PER FRIEND",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      "Invite Friends,\nEarn Free Washes",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.6,
                        height: 1.12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Friends get ₹20 off on signup & you pocket ₹50 after their 1st order.",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Overlapping Ticket Voucher Card
        Padding(
          padding: EdgeInsets.only(
            top: topPadding + 225,
            left: 16,
            right: 16,
          ),
          child: _buildPerforatedVoucherCard(),
        ),
      ],
    );
  }

  Widget _buildPerforatedVoucherCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top Highlight Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: const BoxDecoration(
              color: Color(0xFFFFF5EC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.local_fire_department_rounded,
                    color: _primaryOrange, size: 15),
                const SizedBox(width: 6),
                Text(
                  "DOUBLE REWARD BONUS ACTIVE",
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: _primaryOrange.withOpacity(0.95),
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),

          // Ticket Cutout Divider
          SizedBox(
            height: 20,
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: _canvasBg,
                    borderRadius:
                    BorderRadius.horizontal(right: Radius.circular(10)),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final dashCount = (constraints.maxWidth / 10).floor();
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          dashCount,
                              (_) =>
                              Container(
                                width: 5,
                                height: 1.2,
                                color: Colors.grey.shade300,
                              ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  width: 10,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: _canvasBg,
                    borderRadius:
                    BorderRadius.horizontal(left: Radius.circular(10)),
                  ),
                ),
              ],
            ),
          ),

          // Referral Code Box
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            child: InkWell(
              onTap: _handleCopy,
              borderRadius: BorderRadius.circular(14),
              child: DottedBorder(
                color: _primaryOrange.withOpacity(0.45),
                strokeWidth: 1.4,
                dashPattern: const [6, 4],
                borderType: BorderType.RRect,
                radius: const Radius.circular(14),
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBF7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "YOUR INVITE CODE",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: _textSecondary,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              widget.referralCode,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.2,
                                color: _primaryOrange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isCopied
                              ? const Color(0xFF16A34A)
                              : _textPrimary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isCopied
                                  ? Icons.check_rounded
                                  : Icons.copy_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isCopied ? "COPIED" : "COPY",
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _statTile(
              icon: Icons.account_balance_wallet_rounded,
              iconBg: const Color(0xFFFFF3E6),
              iconColor: _primaryOrange,
              value: "₹$totalEarned",
              valueColor: _primaryOrange,
              label: "Total Cashback",
            ),
          ),
          Container(
            width: 1,
            height: 44,
            color: Colors.grey.shade200,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _statTile(
              icon: Icons.group_add_rounded,
              iconBg: const Color(0xFFECFDF5),
              iconColor: const Color(0xFF16A34A),
              value: "$totalReferrals",
              valueColor: _textPrimary,
              label: "Friends Joined",
            ),
          ),
        ],
      ),
    );
  }

  Widget _statTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required Color valueColor,
    required String label,
  }) {
    return Row(
      children: [
        Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: valueColor,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: _textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMilestoneCard() {
    final remaining = (referralGoal - totalReferrals).clamp(0, referralGoal);
    final isUnlocked = totalReferrals >= referralGoal;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.emoji_events_rounded,
                    color: _primaryOrange, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Super Referrer Milestone",
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                        color: _textPrimary,
                      ),
                    ),
                    Text(
                      "Unlock ₹100 extra wallet bonus",
                      style: TextStyle(
                        fontSize: 12,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isUnlocked
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFF4F5F8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "$totalReferrals/$referralGoal",
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                    color: isUnlocked
                        ? const Color(0xFF16A34A)
                        : _textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Gamified Node Stepper
          Row(
            children: List.generate(referralGoal, (index) {
              final isDone = index < totalReferrals;
              final isGoalNode = index == referralGoal - 1;

              return Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: isDone
                            ? const LinearGradient(
                          colors: [_primaryOrange, _deepAccent],
                        )
                            : null,
                        color: isDone ? null : const Color(0xFFF1F5F9),
                        border: Border.all(
                          color: isGoalNode && !isDone
                              ? _primaryOrange
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: isDone
                            ? const Icon(Icons.check_rounded,
                            size: 15, color: Colors.white)
                            : isGoalNode
                            ? const Icon(Icons.card_giftcard_rounded,
                            size: 14, color: _primaryOrange)
                            : Text(
                          "${index + 1}",
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: _textSecondary,
                          ),
                        ),
                      ),
                    ),
                    if (index < referralGoal - 1)
                      Expanded(
                        child: Container(
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: index < totalReferrals - 1
                                ? _primaryOrange
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isUnlocked
                  ? "🎉 Milestone unlocked! ₹100 bonus has been added to your wallet."
                  : "Invite $remaining more ${remaining == 1
                  ? 'friend'
                  : 'friends'} to claim your ₹100 bonus reward.",
              style: const TextStyle(
                color: _textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorksCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "How It Works",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 18),
          _stepItem(
            step: "1",
            icon: Icons.ios_share_rounded,
            tint: const Color(0xFF3B82F6),
            title: "Share your invite link",
            desc: "Send your referral code to friends via WhatsApp or social apps.",
          ),
          _stepItem(
            step: "2",
            icon: Icons.person_add_alt_1_rounded,
            tint: const Color(0xFF8B5CF6),
            title: "Friend signs up & gets ₹20",
            desc: "Your friend receives ₹20 instant wallet credit on registration.",
          ),
          _stepItem(
            step: "3",
            icon: Icons.celebration_rounded,
            tint: _primaryOrange,
            title: "You earn ₹50 cashback",
            desc: "Once they complete their first wash order, ₹50 hits your wallet.",
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _stepItem({
    required String step,
    required IconData icon,
    required Color tint,
    required String title,
    required String desc,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: tint.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: tint),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 30,
                margin: const EdgeInsets.symmetric(vertical: 4),
                color: Colors.grey.shade200,
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: const TextStyle(
                    color: _textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
                if (!isLast) const SizedBox(height: 14),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityHistory() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("referrals")
          .where("referrerUid",
          isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? "")
          .orderBy("createdAt", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint("Referral history error: ${snapshot.error}");

          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: Text(
                "Unable to load referral history. Please try again.",
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: _primaryOrange,
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                child: Row(
                  children: [
                    const Text(
                      "Your Referrals",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: _textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "${docs.length} Earned",
                        style: const TextStyle(
                          color: _primaryOrange,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Colors.grey.shade100),
              if (docs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 28),
                  child: Column(
                    children: [
                      Icon(Icons.group_outlined,
                          size: 36, color: Colors.grey.shade300),
                      const SizedBox(height: 8),
                      const Text(
                        "No referrals yet",
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Share your code with friends to start earning wallet rewards.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: _textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) =>
                      Padding(
                        padding: const EdgeInsets.only(left: 72),
                        child: Divider(height: 1, color: Colors.grey.shade100),
                      ),
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final name = data["userName"]?.toString() ?? "New User";
                    final photo = data["userPhoto"]?.toString();
                    final amount = (data["amount"] as num?)?.toInt() ?? 50;
                    final createdAt = data["createdAt"] is Timestamp
                        ? (data["createdAt"] as Timestamp).toDate()
                        : null;
                    final joined =
                    createdAt == null ? "Recently" : timeago.format(createdAt);

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: _primaryOrange.withOpacity(0.12),
                            backgroundImage:
                            photo != null && photo
                                .toString()
                                .isNotEmpty
                                ? NetworkImage(photo)
                                : null,
                            child: (photo == null || photo
                                .toString()
                                .isEmpty)
                                ? Text(
                              name.isNotEmpty
                                  ? name[0].toUpperCase()
                                  : "U",
                              style: const TextStyle(
                                color: _primaryOrange,
                                fontWeight: FontWeight.w500,
                              ),
                            )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: _textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Joined $joined",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              "+₹$amount",
                              style: const TextStyle(
                                color: Color(0xFF16A34A),
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomShareDock() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery
              .of(context)
              .padding
              .bottom + 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Primary Invite CTA
            Expanded(
              child: SizedBox(
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_primaryOrange, _deepAccent],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: _primaryOrange.withOpacity(0.32),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _triggerShare,
                    icon: const Icon(Icons.share_rounded,
                        size: 19, color: Colors.white),
                    label: const Text(
                      "Invite Friends Now",
                      style: TextStyle(
                        fontSize: 15.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Quick Copy Icon Button
            SizedBox(
              height: 52,
              width: 52,
              child: OutlinedButton(
                onPressed: _handleCopy,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  side: BorderSide(color: Colors.grey.shade300, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  backgroundColor: Colors.white,
                ),
                child: Icon(
                  isCopied ? Icons.check_rounded : Icons.copy_rounded,
                  color: isCopied ? const Color(0xFF16A34A) : _textPrimary,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}