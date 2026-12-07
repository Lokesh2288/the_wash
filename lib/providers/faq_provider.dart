import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/faq_model.dart';
import '../services/faq_service.dart';

/// ---------------------------------------------------------------------------
/// FAQ Service
/// ---------------------------------------------------------------------------

final faqServiceProvider = Provider<FaqService>((ref) {
  return FaqService();
});

/// ---------------------------------------------------------------------------
/// All FAQs (Realtime)
/// ---------------------------------------------------------------------------

final faqListProvider = StreamProvider<List<FaqModel>>((ref) {
  return ref.watch(faqServiceProvider).watchFaqs();
});

/// ---------------------------------------------------------------------------
/// One Time Fetch
/// ---------------------------------------------------------------------------

final faqFutureProvider = FutureProvider<List<FaqModel>>((ref) {
  return ref.watch(faqServiceProvider).getFaqs();
});

/// ---------------------------------------------------------------------------
/// Featured FAQs
/// ---------------------------------------------------------------------------

final featuredFaqProvider = FutureProvider<List<FaqModel>>((ref) {
  return ref.watch(faqServiceProvider).getFeaturedFaqs();
});

/// ---------------------------------------------------------------------------
/// Categories
/// ---------------------------------------------------------------------------

final faqCategoriesProvider =
FutureProvider<List<FaqCategory>>((ref) {
  return ref.watch(faqServiceProvider).getCategories();
});

/// ---------------------------------------------------------------------------
/// Selected Category
/// ---------------------------------------------------------------------------

final selectedFaqCategoryProvider =
StateProvider<String>((ref) => 'all');

/// ---------------------------------------------------------------------------
/// Search
/// ---------------------------------------------------------------------------

final faqSearchProvider =
StateProvider<String>((ref) => '');

/// ---------------------------------------------------------------------------
/// Selected Service
///
///
/// all
/// car_wash
/// ac_cleaning
/// solar_cleaning
/// laundry
/// water_tank_cleaning
/// ---------------------------------------------------------------------------

final selectedFaqServiceProvider =
StateProvider<String>((ref) => 'all');

/// ---------------------------------------------------------------------------
/// Filtered FAQs
/// ---------------------------------------------------------------------------

final filteredFaqProvider =
Provider<AsyncValue<List<FaqModel>>>((ref) {
  final faqAsync = ref.watch(faqListProvider);

  final category = ref.watch(selectedFaqCategoryProvider);

  final search = ref.watch(faqSearchProvider);

  final service = ref.watch(selectedFaqServiceProvider);

  return faqAsync.whenData((faqs) {
    List<FaqModel> filtered = List.from(faqs);

    //--------------------------------------------------
    // Category
    //--------------------------------------------------

    if (category != "all") {
      filtered = filtered.where((faq) {
        return faq.category.id == category;
      }).toList();
    }

    //--------------------------------------------------
    // Service
    //--------------------------------------------------

    if (service != "all") {
      filtered = filtered.where((faq) {
        return faq.services.contains(service) ||
            faq.services.contains("all");
      }).toList();
    }

    //--------------------------------------------------
    // Search
    //--------------------------------------------------

    if (search
        .trim()
        .isNotEmpty) {
      final keyword = search.toLowerCase();

      filtered = filtered.where((faq) {
        final keywordMatch = faq.keywords.any(
              (e) => e.toLowerCase().contains(keyword),
        );

        return faq.question
            .toLowerCase()
            .contains(keyword) ||
            faq.answer
                .toLowerCase()
                .contains(keyword) ||
            faq.category.name
                .toLowerCase()
                .contains(keyword) ||
            keywordMatch;
      }).toList();
    }

    //--------------------------------------------------
    // Sort
    //--------------------------------------------------

    filtered.sort((a, b) {
      if (a.featured != b.featured) {
        return a.featured ? -1 : 1;
      }

      return a.sortOrder.compareTo(b.sortOrder);
    });

    return filtered;
  });
});

/// ---------------------------------------------------------------------------
/// FAQ Count
/// ---------------------------------------------------------------------------

final faqCountProvider = Provider<int>((ref) {
  final faqs = ref.watch(filteredFaqProvider);

  return faqs.maybeWhen(
    data: (list) => list.length,
    orElse: () => 0,
  );
});

/// ---------------------------------------------------------------------------
/// Has Search
/// ---------------------------------------------------------------------------

final hasSearchProvider = Provider<bool>((ref) {
  return ref
      .watch(faqSearchProvider)
      .trim()
      .isNotEmpty;
});

/// ---------------------------------------------------------------------------
/// Has FAQs
/// ---------------------------------------------------------------------------

final hasFaqProvider = Provider<bool>((ref) {
  final faqs = ref.watch(filteredFaqProvider);

  return faqs.maybeWhen(
    data: (list) => list.isNotEmpty,
    orElse: () => false,
  );
});

/// ---------------------------------------------------------------------------
/// Popular FAQs
///
/// Top viewed FAQs
/// ---------------------------------------------------------------------------

final popularFaqProvider =
Provider<AsyncValue<List<FaqModel>>>((ref) {
  final faqAsync = ref.watch(faqListProvider);

  return faqAsync.whenData((list) {
    final faqs = [...list];

    faqs.sort(
          (a, b) => b.views.compareTo(a.views),
    );

    return faqs.take(10).toList();
  });
});

/// ---------------------------------------------------------------------------
/// Featured Count
/// ---------------------------------------------------------------------------

final featuredFaqCountProvider =
Provider<int>((ref) {
  final faqs = ref.watch(filteredFaqProvider);

  return faqs.maybeWhen(
    data: (list) =>
    list
        .where((e) => e.featured)
        .length,
    orElse: () => 0,
  );
});

/// ---------------------------------------------------------------------------
/// Refresh FAQs
/// ---------------------------------------------------------------------------

final refreshFaqProvider =
Provider<Future<void> Function()>((ref) {
  return () async {
    ref.invalidate(faqListProvider);
    ref.invalidate(faqFutureProvider);
    ref.invalidate(faqCategoriesProvider);
    ref.invalidate(featuredFaqProvider);
  };
});