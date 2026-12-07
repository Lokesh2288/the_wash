import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AgentDetailsBottomSheet extends StatelessWidget {
  final String publicAgentId;
  final String agentDocumentId;
  final String name;
  final String phone;
  final String photo;
  final double rating;
  final int totalReviews;
  final int jobs;
  final String vehicleType;
  final String vehicleNumber;
  final bool showCallButton;
  final VoidCallback? onCall;
  final VoidCallback? onMessage;

  const AgentDetailsBottomSheet({
    super.key,
    required this.publicAgentId,
    required this.agentDocumentId,
    required this.name,
    required this.phone,
    required this.photo,
    required this.rating,
    required this.totalReviews,
    required this.jobs,
    required this.vehicleType,
    required this.vehicleNumber,
    required this.showCallButton,
    this.onCall,
    this.onMessage,
  });

  static Future<void> show(BuildContext context, {
    required String publicAgentId,
    required String agentDocumentId,
    required String name,
    required String phone,
    required String photo,
    required double rating,
    required int totalReviews,
    required int jobs,
    required String vehicleType,
    required String vehicleNumber,
    required bool showCallButton,
    VoidCallback? onCall,
    VoidCallback? onMessage,
  }) {
    HapticFeedback.lightImpact();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) =>
          AgentDetailsBottomSheet(
            publicAgentId: publicAgentId,
            agentDocumentId: agentDocumentId,
            name: name,
            phone: phone,
            photo: photo,
            rating: rating,
            totalReviews: totalReviews,
            jobs: jobs,
            vehicleType: vehicleType,
            vehicleNumber: vehicleNumber,
            showCallButton: showCallButton,
            onCall: onCall,
            onMessage: onMessage,
          ),
    );
  }

  // Urban Company / Blinkit inspired clean palette & light typography
  static const Color _primaryOrange = Color(0xFFFF6B00);
  static const Color _surfaceLight = Color(0xFFF8F9FA);
  static const Color _borderLight = Color(0xFFE5E7EB);
  static const Color _textPrimary = Color(0xFF1F242D);
  static const Color _textBody = Color(0xFF374151);
  static const Color _textSecondary = Color(0xFF6B7280);

  String _initials(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'A';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length.clamp(1, 2))
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery
        .of(context)
        .padding
        .bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      snap: true,
      snapSizes: const [0.65, 0.85, 0.95],
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 24,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildHeader(context),
              const Divider(height: 1, thickness: 1, color: _borderLight),
              Expanded(
                child: CustomScrollView(
                  controller: scrollController,
                  physics: const ClampingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildUrbanCompanyHeroProfile(),
                            const SizedBox(height: 16),
                            _buildTrustGuaranteesCard(),
                            if (vehicleType.isNotEmpty ||
                                vehicleNumber.isNotEmpty) ...[
                              const SizedBox(height: 22),
                              _buildSectionTitle('Vehicle Details'),
                              const SizedBox(height: 10),
                              _buildVehicleCard(),
                            ],
                            const SizedBox(height: 24),
                            _buildReviewsHeader(),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),
                    _buildReviewsSliver(),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 24),
                    ),
                  ],
                ),
              ),
              _buildStickyFooter(bottomInset),
            ],
          ),
        );
      },
    );
  }

  /// ================= TOP DRAG HANDLE & MINIMAL HEADER =================
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
      child: Column(
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Assigned Professional',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.25,
                    color: _textPrimary,
                  ),
                ),
              ),
              Material(
                color: _surfaceLight,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Close',
                  constraints:
                  const BoxConstraints(minWidth: 36, minHeight: 36),
                  padding: EdgeInsets.zero,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: _textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// ================= URBAN COMPANY STYLE PROFILE HERO =================
  Widget _buildUrbanCompanyHeroProfile() {
    final displayName = name
        .trim()
        .isEmpty ? 'Service Partner' : name.trim();
    final displayAgentId =
    publicAgentId
        .trim()
        .isEmpty ? agentDocumentId : publicAgentId;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar with Verified Check Badge overlay
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFE5E7EB),
                        width: 1.2,
                      ),
                    ),
                    child: ClipOval(
                      child: photo
                          .trim()
                          .isEmpty
                          ? _avatarFallback(displayName)
                          : CachedNetworkImage(
                        imageUrl: photo,
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            _avatarFallback(displayName),
                        errorWidget: (_, __, ___) =>
                            _avatarFallback(displayName),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        size: 20,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),

              // Name, ID & UC-style rating pill
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.25,
                              color: _textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // UC Green Rating Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.star_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Verified Service Specialist',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: _textSecondary,
                      ),
                    ),
                    if (displayAgentId
                        .trim()
                        .isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _surfaceLight,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _borderLight),
                        ),
                        child: Text(
                          'ID: $displayAgentId',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: _textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFF1F5F9)),
          ),

          // Unified 3-column metrics bar (Jobs | Rating | Reviews)
          Row(
            children: [
              Expanded(
                child: _metricColumn(
                  value: '$jobs+',
                  label: 'Jobs Done',
                ),
              ),
              Container(width: 1, height: 28, color: _borderLight),
              Expanded(
                child: _metricColumn(
                  value: '${rating.toStringAsFixed(1)} ★',
                  label: 'Avg Rating',
                ),
              ),
              Container(width: 1, height: 28, color: _borderLight),
              Expanded(
                child: _metricColumn(
                  value: '$totalReviews',
                  label: totalReviews == 1 ? 'Review' : 'Reviews',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback(String displayName) {
    return Container(
      color: const Color(0xFFFFF3E5),
      alignment: Alignment.center,
      child: Text(
        _initials(displayName),
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: _primaryOrange,
        ),
      ),
    );
  }

  Widget _metricColumn({required String value, required String label}) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: _textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w400,
            color: _textSecondary,
          ),
        ),
      ],
    );
  }

  /// ================= UC TRUST & SAFETY BADGE LIST =================
  Widget _buildTrustGuaranteesCard() {
    const items = [
      (
      Color(0xFF10B981),
      Icons.verified_user_rounded,
      'Background verified & ID checked'
      ),
      (
      Color(0xFF3B82F6),
      Icons.workspace_premium_rounded,
      'Trained & certified service professional'
      ),
      (
      Color(0xFF8B5CF6),
      Icons.health_and_safety_rounded,
      'Follows standard hygiene & safety protocol'
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderLight),
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isLast = index == items.length - 1;
          return Column(
            children: [
              Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: item.$1,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item.$2, size: 14, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.$3,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: _textBody,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                const Divider(
                  height: 1,
                  indent: 50,
                  endIndent: 14,
                  color: Color(0xFFE5E7EB),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: _textPrimary,
      ),
    );
  }

  Widget _buildVehicleCard() {
    final hasBoth = vehicleType.isNotEmpty && vehicleNumber.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderLight),
      ),
      child: Column(
        children: [
          if (vehicleType.isNotEmpty)
            _infoRow(
              Icons.directions_car_outlined,
              'Vehicle Type',
              vehicleType,
            ),
          if (hasBoth)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: Color(0xFFF1F5F9)),
            ),
          if (vehicleNumber.isNotEmpty)
            _infoRow(
              Icons.pin_outlined,
              'Vehicle Number',
              vehicleNumber,
            ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String title, String value) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _surfaceLight,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: _textSecondary),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13.5,
            color: _textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: _textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewsHeader() {
    return Row(
      children: [
        _buildSectionTitle('Customer Reviews'),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _surfaceLight,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _borderLight),
          ),
          child: Text(
            '$totalReviews ${totalReviews == 1 ? 'review' : 'reviews'}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewsSliver() {
    return _AgentReviewsSliver(
      publicAgentId: publicAgentId,
      agentDocumentId: agentDocumentId,
      totalReviews: totalReviews,
      initialsBuilder: _initials,
    );
  }

  Widget _buildStickyFooter(double bottomInset) {
    return Container(
      padding:
      EdgeInsets.fromLTRB(20, 12, 20, bottomInset > 0 ? bottomInset : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _borderLight)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          if (showCallButton) ...[
            Expanded(
              child: _actionButton(
                icon: Icons.call_rounded,
                label: 'Call him',
                onPressed: onCall,
                primary: true,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: _actionButton(
              icon: Icons.chat_bubble_outline_rounded,
              label: 'Send message',
              onPressed: onMessage,
              primary: false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool primary,
  }) {
    return SizedBox(
      height: 46,
      child: primary
          ? ElevatedButton.icon(
        onPressed: onPressed == null
            ? null
            : () {
          HapticFeedback.selectionClick();
          onPressed();
        },
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryOrange,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _primaryOrange.withValues(alpha: 0.4),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      )
          : OutlinedButton.icon(
        onPressed: onPressed == null
            ? null
            : () {
          HapticFeedback.selectionClick();
          onPressed();
        },
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _primaryOrange,
          side: const BorderSide(color: _primaryOrange, width: 1.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }
}

class _AgentReviewsSliver extends StatefulWidget {
  final String publicAgentId;
  final String agentDocumentId;
  final int totalReviews;
  final String Function(String) initialsBuilder;

  const _AgentReviewsSliver({
    required this.publicAgentId,
    required this.agentDocumentId,
    required this.totalReviews,
    required this.initialsBuilder,
  });

  @override
  State<_AgentReviewsSliver> createState() => _AgentReviewsSliverState();
}

class _AgentReviewsSliverState extends State<_AgentReviewsSliver> {
  static const int _initialReviewCount = 5;
  bool _showAll = false;

  String _formatReviewDate(dynamic value) {
    DateTime? date;
    if (value is Timestamp) date = value.toDate();
    if (value is DateTime) date = value;
    if (date == null) return '';

    final difference = DateTime.now().difference(date);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) {
      final minutes = difference.inMinutes;
      return '$minutes ${minutes == 1 ? 'min' : 'mins'} ago';
    }
    if (difference.inDays < 1) {
      final hours = difference.inHours;
      return '$hours ${hours == 1 ? 'hr' : 'hrs'} ago';
    }
    if (difference.inDays < 7) {
      final days = difference.inDays;
      return '$days ${days == 1 ? 'day' : 'days'} ago';
    }
    if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    }
    final months = (difference.inDays / 30).floor();
    if (months < 12) return '$months ${months == 1 ? 'month' : 'months'} ago';
    final years = (difference.inDays / 365).floor();
    return '$years ${years == 1 ? 'year' : 'years'} ago';
  }

  @override
  Widget build(BuildContext context) {
    final lookupId = widget.agentDocumentId
        .trim()
        .isNotEmpty
        ? widget.agentDocumentId
        : widget.publicAgentId;

    if (lookupId
        .trim()
        .isEmpty) {
      return const SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverToBoxAdapter(
          child: _ReviewStatusCard(
            icon: Icons.info_outline_rounded,
            message: 'Partner review information is unavailable.',
          ),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('agentId', isEqualTo: lookupId)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Color(0xFFFF6B00),
                ),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: _ReviewStatusCard(
                icon: Icons.error_outline_rounded,
                message: 'Unable to load reviews right now.',
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: _ReviewStatusCard(
                icon: Icons.rate_review_outlined,
                message: 'No customer reviews yet.',
              ),
            ),
          );
        }

        final visibleCount = _showAll
            ? docs.length
            : (docs.length > _initialReviewCount
            ? _initialReviewCount
            : docs.length);
        final hasMore = docs.length > _initialReviewCount;

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) {
                if (index < visibleCount) {
                  final review = docs[index].data();
                  final rating = (review['rating'] as num?)?.toDouble() ?? 0.0;
                  final reviewText = (review['review'] ?? '').toString().trim();
                  final rawName =
                  (review['userName'] ?? 'Customer').toString().trim();
                  final customerName = rawName.isEmpty ? 'Customer' : rawName;
                  final date = _formatReviewDate(
                    review['createdAt'] ?? review['reviewDate'],
                  );
                  final reviewerSubtitle = [
                    (review['userRole'] ??
                        review['role'] ??
                        review['designation'] ??
                        '')
                        .toString()
                        .trim(),
                    (review['companyName'] ?? review['company'] ?? '')
                        .toString()
                        .trim(),
                  ].where((value) => value.isNotEmpty).join(' — ');

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ReviewTile(
                      customerName: customerName,
                      rating: rating,
                      reviewText: reviewText,
                      dateText: date,
                      subtitle: reviewerSubtitle,
                      initials: widget.initialsBuilder(customerName),
                      photoUrl: (review['userPhoto'] ??
                          review['photoURL'] ??
                          review['profileImage'] ??
                          review['photo'] ??
                          '')
                          .toString(),
                      reviewerRole: (review['userRole'] ??
                          review['role'] ??
                          review['company'] ??
                          '')
                          .toString(),
                    ),
                  );
                }

                if (hasMore && !_showAll) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 14),
                    child: Center(
                      child: TextButton(
                        onPressed: () => setState(() => _showAll = true),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFFF6B00),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View all ${docs.length} reviews',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
              childCount: visibleCount + (hasMore && !_showAll ? 1 : 0),
            ),
          ),
        );
      },
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final String customerName;
  final double rating;
  final String reviewText;
  final String dateText;
  final String initials;
  final String photoUrl;
  final String reviewerRole;
  final String subtitle;

  const _ReviewTile({
    required this.customerName,
    required this.rating,
    required this.reviewText,
    required this.dateText,
    required this.initials,
    this.photoUrl = '',
    this.reviewerRole = '',
    this.subtitle = '',
  });

  @override
  Widget build(BuildContext context) {
    final safeRating = rating.clamp(0.0, 5.0).toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEFF2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFFF3F4F6),
                backgroundImage: photoUrl
                    .trim()
                    .isNotEmpty
                    ? CachedNetworkImageProvider(photoUrl.trim())
                    : null,
                child: photoUrl
                    .trim()
                    .isEmpty
                    ? Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4B5563),
                  ),
                )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F242D),
                      ),
                    ),
                    if (subtitle
                        .trim()
                        .isNotEmpty ||
                        reviewerRole
                            .trim()
                            .isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle
                            .trim()
                            .isNotEmpty ? subtitle : reviewerRole,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        ...List.generate(5, (index) {
                          final filled = safeRating >= index + 1;
                          final half = !filled && safeRating > index;
                          return Icon(
                            half ? Icons.star_half_rounded : Icons.star_rounded,
                            size: 13.5,
                            color: filled || half
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFFE5E7EB),
                          );
                        }),
                        const SizedBox(width: 5),
                        Text(
                          safeRating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (dateText.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  dateText,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ],
          ),
          if (reviewText.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFF3F4F6)),
            const SizedBox(height: 10),
            Text(
              reviewText,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Color(0xFF4B5563),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewStatusCard extends StatelessWidget {
  final IconData icon;
  final String message;

  const _ReviewStatusCard({
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      decoration: BoxDecoration(
        color: AgentDetailsBottomSheet._surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AgentDetailsBottomSheet._borderLight),
      ),
      child: Column(
        children: [
          Icon(icon, size: 26, color: AgentDetailsBottomSheet._textSecondary),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: AgentDetailsBottomSheet._textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}