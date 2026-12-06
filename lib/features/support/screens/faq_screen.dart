import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:the_wash/providers/faq_provider.dart';
import 'package:the_wash/models/faq_model.dart';
import '../widgets/support_error.dart';
import '../widgets/support_shimmer.dart';

class FaqScreen extends ConsumerStatefulWidget {
  const FaqScreen({super.key});

  @override
  ConsumerState<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends ConsumerState<FaqScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(faqListProvider);
    ref.invalidate(faqCategoriesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final faqAsync = ref.watch(filteredFaqProvider);
    final categoriesAsync = ref.watch(faqCategoriesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFFFF),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        leading: Navigator.canPop(context)
            ? IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
            size: 20,
          ),
          onPressed: () => Navigator.maybePop(context),
        )
            : null,
        title: const Text(
          'FAQs',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: Color(0xFF424242),
        onRefresh: _refresh,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.white,
              child: Column(
                children: [
                  // Modern Search Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(
                            fontSize: 15, color: Colors.black),
                        decoration: InputDecoration(
                          hintText: 'Search for help...',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 15,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: Colors.grey.shade600,
                            size: 22,
                          ),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                            icon: Icon(
                              Icons.cancel,
                              color: Colors.grey.shade600,
                              size: 18,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(faqSearchProvider.notifier)
                                  .state = '';
                              setState(() {});
                            },
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        onChanged: (v) {
                          ref
                              .read(faqSearchProvider.notifier)
                              .state = v;
                          setState(() {});
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),
                  // INFO Box
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8F2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFFFE0B2),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF8A00),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.help_outline_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Frequently Asked Questions',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF212121),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Find quick answers about bookings, payments, services, cancellations, and more without contacting support.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.45,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Modern Filter Chips
                  SizedBox(
                    height: 40,
                    child: categoriesAsync.when(
                      loading: () => const SizedBox(),
                      error: (_, __) => const SizedBox(),
                      data: (cats) {
                        final selected = ref.watch(selectedFaqCategoryProvider);
                        return ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: cats.length,
                          itemBuilder: (_, i) {
                            final cat = cats[i];
                            final active = selected == cat.id;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                showCheckmark: false,
                                label: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _getCategoryIcon(cat.icon),
                                      size: 16,
                                      color: active ? Colors.white : Colors
                                          .black87,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      cat.name,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: active
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                                selected: active,
                                selectedColor: const Color(0xFF424242),
                                backgroundColor: const Color(0xFFF5F5F5),
                                elevation: 0,
                                pressElevation: 0,
                                side: BorderSide.none,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                onSelected: (_) {
                                  ref
                                      .read(
                                      selectedFaqCategoryProvider.notifier)
                                      .state = cat.id;
                                },
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // if (faq.featured)
            //   Container(
            //     padding: const EdgeInsets.symmetric(
            //       horizontal: 8,
            //       vertical: 4,
            //     ),
            //     decoration: BoxDecoration(
            //       color: const Color(0xFFFFF3E0),
            //       borderRadius: BorderRadius.circular(20),
            //     ),
            //     child: const Text(
            //       "POPULAR",
            //     ),
            //   ),
            // FAQ Items List
            Expanded(
              child: faqAsync.when(
                loading: () => const SupportShimmer(),
                error: (e, _) =>
                    SupportErrorWidget(
                      message: e.toString(),
                      onRetry: () => ref.invalidate(faqListProvider),
                    ),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF8F8F8),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No FAQs found',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Try searching with a different keyword',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, index) {
                      return _FaqTile(faq: items[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqTile extends ConsumerWidget {
  final FaqModel faq;

  const _FaqTile({
    super.key,
    required this.faq,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Theme(
        // Disables divider lines above/below ExpansionTile when expanded
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          // AnimationStyle(duration: Duration(milliseconds: 250),
          // ),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _getCategoryIcon(faq.category.icon),
              color: Colors.black,
              size: 20,
            ),
          ),
          title: Text(
            faq.question,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: Colors.black,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              faq.category.name,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                faq.answer,
                style: TextStyle(
                  height: 1.5,
                  fontSize: 14,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
          ],
          onExpansionChanged: (expanded) {
            if (expanded) {
              ref
                  .read(faqServiceProvider)
                  .incrementViews(faq.id);
            }
          },
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Category Icon Helper
/// ---------------------------------------------------------------------------

IconData _getCategoryIcon(String icon) {
  switch (icon) {
    case 'calendar_today':
      return Icons.calendar_today_rounded;

    case 'payments':
      return Icons.payments_rounded;

    case 'receipt':
      return Icons.receipt_long_rounded;

    case 'support':
      return Icons.support_agent_rounded;

    case 'local_car_wash':
      return Icons.local_car_wash_rounded;

    case 'ac_unit':
      return Icons.ac_unit_rounded;

    case 'solar_power':
      return Icons.solar_power_rounded;

    case 'water_drop':
      return Icons.water_drop_rounded;

    case 'local_laundry_service':
      return Icons.local_laundry_service_rounded;

    case 'person':
      return Icons.person_rounded;

    case 'notifications':
      return Icons.notifications_active_rounded;

    case 'discount':
      return Icons.local_offer_rounded;

    case 'privacy':
      return Icons.privacy_tip_rounded;

    case 'security':
      return Icons.security_rounded;

    case 'settings':
      return Icons.settings_rounded;

    default:
      return Icons.help_outline_rounded;
  }
}