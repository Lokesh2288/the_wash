import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:confetti/confetti.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';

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

  @override
  void initState() {
    super.initState();
    confettiController =
        ConfettiController(duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    confettiController.dispose();
    super.dispose();
  }

  Future<String> createReferralLink(String code) async {
    return "https://thewash.app/ref?code=$code";
  }

  void _handleCopy() {
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: widget.referralCode));
    setState(() {
      isCopied = true;
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          isCopied = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Tall Dark Header (Expanded from the top)
                  Container(
                    padding: const EdgeInsets.only(bottom: 30),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF424242),
                          Color(0xFF262626),
                        ],
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Stack(
                        children: [
                          Positioned(
                            right: -25,
                            top: 40,
                            // Slightly offset downwards to sit nicely in the taller space
                            child: Opacity(
                              opacity: 0.9,
                              child: Lottie.asset(
                                'assets/animations/gift.json',
                                height: 160,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          // INCREASED TOP PADDING: Changed from 40 to 80 to push everything down from the top
                          const Padding(
                            padding: EdgeInsets.fromLTRB(24, 80, 140, 30),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "Refer & Get Rewards",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.8,
                                    height: 1.05,
                                  ),
                                ),
                                SizedBox(height: 10),
                                Text(
                                  "Spread the fresh vibes! Share the complete clean experience and you both save!",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 15,
                                    height: 1.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 2. Scrollable Body Content
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [

                        /// Voucher Card (Sits cleanly right after the dark box)
                        _buildVoucherCard(),
                        const SizedBox(height: 20),

                        /// Achievements Card
                        _buildStatDashboard(),
                        const SizedBox(height: 20),

                        /// Milestone Progress Card
                        _buildMilestoneTracker(),
                        const SizedBox(height: 20),

                        /// How it works Process Card
                        _buildStepByStepGuide(),
                        const SizedBox(height: 20),

                        /// Activities Stream Card
                        _buildActivityHistory(),
                        const SizedBox(height: 120),
                        // Spacer to prevent sticky bottom-bar cutoff
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Custom Translucent Back Button (Floats correctly above the now spacious header)
          Positioned(
            top: MediaQuery
                .of(context)
                .padding
                .top + 10,
            left: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16,
                    color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),

          // Confetti Engine overlay
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: confettiController,
              blastDirection: pi / 2,
              maxBlastForce: 12,
              minBlastForce: 4,
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              gravity: 0.15,
            ),
          ),

          // 4. Floating bottom invite action panel
          _buildFloatingActionPanel(),
        ],
      ),
    );
  }

  Widget _buildVoucherCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              color: const Color(0xFFFFF9F3),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF8A00),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    "LIMITED TIME: DOUBLE REFERRAL BONUS ENROUTE",
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFF8A00),
                      letterSpacing: 0.8,
                    ),
                  )
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: InkWell(
                onTap: _handleCopy,
                borderRadius: BorderRadius.circular(12),
                child: DottedBorder(
                  color: const Color(0xFFE2E8F0),
                  strokeWidth: 1.5,
                  dashPattern: const [6, 4],
                  borderType: BorderType.RRect,
                  radius: const Radius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    color: const Color(0xFFFAFAFA),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "YOUR REFERRAL CODE",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.grey.shade500,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.referralCode,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16,
                              vertical: 10),
                          decoration: BoxDecoration(
                            color: isCopied
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFF424242),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isCopied ? Icons.check_circle_rounded : Icons
                                    .copy_rounded,
                                size: 14,
                                color: isCopied
                                    ? const Color(0xFF2E7D32)
                                    : Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isCopied ? "Copied" : "Copy",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: isCopied
                                      ? const Color(0xFF2E7D32)
                                      : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatDashboard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Your Achievements",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                          Icons.people_alt_rounded, color: Color(0xFF2E7D32),
                          size: 20),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "$totalReferrals Joined",
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Total Referrals",
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade500),
                        )
                      ],
                    )
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: const Color(0xFFEEEEEE)),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4EB),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.account_balance_wallet_rounded,
                          color: Color(0xFFFF8A00), size: 18),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "₹$totalEarned",
                          style: const TextStyle(fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: Color(0xFFFF8A00)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Total Earned",
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade500),
                        )
                      ],
                    )
                  ],
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMilestoneTracker() {
    double progress = (totalReferrals / referralGoal).clamp(0, 1);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEEEEEE)),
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
                  const Text(
                    "Milestone Progress",
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Complete 5 referrals to claim special bonuses",
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  )
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F3F5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "$totalReferrals / $referralGoal",
                  style: const TextStyle(fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: Colors.black87),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(referralGoal, (index) {
              bool isDone = index < totalReferrals;
              bool isCurrent = index == totalReferrals;
              return Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDone
                            ? const Color(0xFFFF8A00)
                            : (isCurrent
                            ? const Color(0xFF424242)
                            : const Color(0xFFE2E8F0)),
                        border: Border.all(
                          color: isCurrent ? const Color(0xFF424242) : Colors
                              .transparent,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        isDone ? Icons.check : Icons.circle,
                        size: isDone ? 12 : 6,
                        color: Colors.white,
                      ),
                    ),
                    if (index < referralGoal - 1)
                      Expanded(
                        child: Container(
                          height: 3,
                          color: index < totalReferrals - 1
                              ? const Color(0xFFFF8A00)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Text(
            totalReferrals >= referralGoal
                ? "🎉 You've unlocked your reward! Go wash premium!"
                : "Invite ${referralGoal -
                totalReferrals} more friends to secure your ₹100(wallet balance) premium bonus.",
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 12,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepByStepGuide() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Quick Process",
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 20),
          _stepNode(
            icon: Icons.send_rounded,
            title: "Send Invitation",
            desc: "Send your registration code or download link easily.",
          ),
          _stepNode(
            icon: Icons.app_registration_rounded,
            title: "Friend Registers",
            desc: "They get instantly credited ₹20(wallet balance) on successful registration.",
          ),
          _stepNode(
            icon: Icons.done_all_rounded,
            title: "Claim Cashback",
            desc: "Get ₹50(wallet balance) instantly when their first task is cleared.",
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _stepNode({
    required IconData icon,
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
              height: 36,
              width: 36,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F3F5),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 16, color: const Color(0xFF424242)),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 32,
                color: const Color(0xFFE2E8F0),
              )
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.black),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: TextStyle(
                    color: Colors.grey.shade500, fontSize: 11.5, height: 1.3),
              ),
              const SizedBox(height: 12),
            ],
          ),
        )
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
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox();
        }

        final docs = snapshot.data!.docs;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Recent Events",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFEEEEEE)),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                separatorBuilder: (context, index) =>
                const Divider(height: 1, color: Color(0xFFF1F3F5)),
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    leading: Container(
                      height: 36,
                      width: 36,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F5E9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded, color: Color(
                          0xFF2E7D32), size: 16),
                    ),
                    title: const Text(
                      "Task Clear Reward",
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      "Friend registered successfully",
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade400),
                    ),
                    trailing: const Text(
                      "+₹50",
                      style: TextStyle(
                        color: Color(0xFF2E7D32),
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFloatingActionPanel() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: Color(0xFFEEEEEE), width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 54,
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
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: () async {
                HapticFeedback.mediumImpact();
                confettiController.play();

                final link = await createReferralLink(widget.referralCode);

                Share.share(
                  "Join The Wash 🧺\nUse my code: ${widget.referralCode}\n$link",
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.share_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  SizedBox(width: 10),
                  Text(
                    "Invite Friends",
                    style: TextStyle(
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
        ),
      ),
    );
  }
}