import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/faq_model.dart';

class FaqService {
  FaqService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String _collection = 'faqs';

  CollectionReference<Map<String, dynamic>> get _faqCollection =>
      _firestore.collection(_collection);

  // ===========================================================================
  // Get All Active FAQs
  // ===========================================================================

  Future<List<FaqModel>> getFaqs() async {
    final snapshot = await _faqCollection
        .where('active', isEqualTo: true)
        .orderBy('sortOrder')
        .get();

    return snapshot.docs
        .map(FaqModel.fromDocument)
        .toList();
  }

  // ===========================================================================
  // Realtime FAQs
  // ===========================================================================

  Stream<List<FaqModel>> watchFaqs() {
    return _faqCollection
        .where('active', isEqualTo: true)
        .orderBy('sortOrder')
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs.map(FaqModel.fromDocument).toList(),
    );
  }

  // ===========================================================================
  // Featured FAQs
  // ===========================================================================

  Future<List<FaqModel>> getFeaturedFaqs({
    int limit = 5,
  }) async {
    final snapshot = await _faqCollection
        .where('active', isEqualTo: true)
        .where('featured', isEqualTo: true)
        .orderBy('sortOrder')
        .limit(limit)
        .get();

    return snapshot.docs
        .map(FaqModel.fromDocument)
        .toList();
  }

  // ===========================================================================
  // FAQs By Category
  // ===========================================================================

  Future<List<FaqModel>> getFaqsByCategory(String categoryId,) async {
    if (categoryId == "all") {
      return getFaqs();
    }

    final snapshot = await _faqCollection
        .where('active', isEqualTo: true)
        .where('category.id', isEqualTo: categoryId)
        .orderBy('sortOrder')
        .get();

    return snapshot.docs
        .map(FaqModel.fromDocument)
        .toList();
  }

  // ===========================================================================
  // FAQs For Service
  // ===========================================================================

  Future<List<FaqModel>> getFaqsForService(String serviceId,) async {
    final snapshot = await _faqCollection
        .where('active', isEqualTo: true)
        .where(
      'services',
      arrayContainsAny: [
        serviceId,
        'all',
      ],
    )
        .orderBy('sortOrder')
        .get();

    return snapshot.docs
        .map(FaqModel.fromDocument)
        .toList();
  }

  // ===========================================================================
  // Search FAQs
  // ===========================================================================

  Future<List<FaqModel>> searchFaqs(String keyword,) async {
    final faqs = await getFaqs();

    if (keyword
        .trim()
        .isEmpty) {
      return faqs;
    }

    final search = keyword.toLowerCase();

    return faqs.where((faq) {
      final keywordMatch = faq.keywords.any(
            (e) => e.toLowerCase().contains(search),
      );

      return faq.question
          .toLowerCase()
          .contains(search) ||
          faq.answer
              .toLowerCase()
              .contains(search) ||
          faq.category.name
              .toLowerCase()
              .contains(search) ||
          keywordMatch;
    }).toList();
  }

  // ===========================================================================
  // Categories
  // ===========================================================================

  Future<List<FaqCategory>> getCategories() async {
    final faqs = await getFaqs();

    final Map<String, FaqCategory> categories = {
      "all": const FaqCategory(
        id: "all",
        name: "All",
        icon: "apps",
      ),
    };

    for (final faq in faqs) {
      categories[faq.category.id] = faq.category;
    }

    final list = categories.values.toList();

    list.sort((a, b) {
      if (a.id == "all") return -1;
      if (b.id == "all") return 1;

      return a.name.compareTo(b.name);
    });

    return list;
  }

  // ===========================================================================
  // Increment Views
  // ===========================================================================

  Future<void> incrementViews(String faqId,) async {
    await _faqCollection.doc(faqId).update({
      'views': FieldValue.increment(1),
    });
  }

  // ===========================================================================
  // Add FAQ
  // ===========================================================================

  Future<DocumentReference<Map<String, dynamic>>> addFaq(FaqModel faq,) {
    return _faqCollection.add(faq.toMap());
  }

  // ===========================================================================
  // Update FAQ
  // ===========================================================================

  Future<void> updateFaq(FaqModel faq,) {
    return _faqCollection
        .doc(faq.id)
        .update(
      faq.copyWith(
        updatedAt: Timestamp.now(),
      ).toMap(),
    );
  }

  // ===========================================================================
  // Delete FAQ
  // ===========================================================================

  Future<void> deleteFaq(String id,) {
    return _faqCollection.doc(id).delete();
  }

  // ===========================================================================
  // Enable FAQ
  // ===========================================================================

  Future<void> enableFaq(String id,) {
    return _faqCollection.doc(id).update({
      'active': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ===========================================================================
  // Disable FAQ
  // ===========================================================================

  Future<void> disableFaq(String id,) {
    return _faqCollection.doc(id).update({
      'active': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ===========================================================================
  // Toggle Featured
  // ===========================================================================

  Future<void> toggleFeatured({
    required String faqId,
    required bool featured,
  }) {
    return _faqCollection.doc(faqId).update({
      'featured': featured,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}