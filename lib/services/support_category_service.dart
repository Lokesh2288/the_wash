import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/support_category_model.dart';

class SupportCategoryService {
  SupportCategoryService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const String _collection = 'supportCategories';

  CollectionReference<Map<String, dynamic>> get _categoryCollection =>
      _firestore.collection(_collection);

  // ---------------------------------------------------------------------------
  // Get All Active Categories (One Time)
  // ---------------------------------------------------------------------------

  Future<List<SupportCategoryModel>> getCategories() async {
    final snapshot = await _categoryCollection
        .where('isActive', isEqualTo: true)
        .orderBy('sortOrder')
        .get();

    return snapshot.docs
        .map((doc) => SupportCategoryModel.fromDocument(doc))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Realtime Categories
  // ---------------------------------------------------------------------------

  Stream<List<SupportCategoryModel>> watchCategories() {
    return _categoryCollection
        .where('isActive', isEqualTo: true)
        .orderBy('sortOrder')
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs
              .map((doc) => SupportCategoryModel.fromDocument(doc))
              .toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Get Category By ID
  // ---------------------------------------------------------------------------

  Future<SupportCategoryModel?> getCategory(String id,) async {
    final doc = await _categoryCollection.doc(id).get();

    if (!doc.exists) {
      return null;
    }

    return SupportCategoryModel.fromDocument(doc);
  }

  // ---------------------------------------------------------------------------
  // Get Category By Key
  // ---------------------------------------------------------------------------

  Future<SupportCategoryModel?> getCategoryByKey(String key,) async {
    final snapshot = await _categoryCollection
        .where('key', isEqualTo: key)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    return SupportCategoryModel.fromDocument(
      snapshot.docs.first,
    );
  }

  // ---------------------------------------------------------------------------
  // Create Category (Admin)
  // ---------------------------------------------------------------------------

  Future<String> createCategory(SupportCategoryModel category,) async {
    final doc = _categoryCollection.doc();

    await doc.set(
      category.copyWith(
        id: doc.id,
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      ).toMap(),
    );

    return doc.id;
  }

  // ---------------------------------------------------------------------------
  // Update Category (Admin)
  // ---------------------------------------------------------------------------

  Future<void> updateCategory(SupportCategoryModel category,) async {
    await _categoryCollection.doc(category.id).update(
      category.copyWith(
        updatedAt: Timestamp.now(),
      ).toMap(),
    );
  }

  // ---------------------------------------------------------------------------
  // Enable Category
  // ---------------------------------------------------------------------------

  Future<void> enableCategory(String id,) async {
    await _categoryCollection.doc(id).update({
      'isActive': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------------------------------------------
  // Disable Category
  // ---------------------------------------------------------------------------

  Future<void> disableCategory(String id,) async {
    await _categoryCollection.doc(id).update({
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------------------------------------------
  // Delete Category
  // ---------------------------------------------------------------------------

  Future<void> deleteCategory(String id,) async {
    await _categoryCollection.doc(id).delete();
  }

  // ---------------------------------------------------------------------------
  // Check Category Exists
  // ---------------------------------------------------------------------------

  Future<bool> exists(String key,) async {
    final snapshot = await _categoryCollection
        .where('key', isEqualTo: key)
        .limit(1)
        .get();

    return snapshot.docs.isNotEmpty;
  }

  // ---------------------------------------------------------------------------
  // Seed Default Categories
  // ---------------------------------------------------------------------------

  Future<void> seedDefaultCategories() async {
    final defaults = [
      {
        'key': 'booking',
        'name': 'Booking',
        'iconKey': 'booking',
        'color': '#2196F3',
      },
      {
        'key': 'payment',
        'name': 'Payment',
        'iconKey': 'payment',
        'color': '#4CAF50',
      },
      {
        'key': 'refund',
        'name': 'Refund',
        'iconKey': 'refund',
        'color': '#FF9800',
      },
      {
        'key': 'technician',
        'name': 'Technician',
        'iconKey': 'technician',
        'color': '#9C27B0',
      },
      {
        'key': 'invoice',
        'name': 'Invoice',
        'iconKey': 'invoice',
        'color': '#009688',
      },
      {
        'key': 'service',
        'name': 'Service Quality',
        'iconKey': 'service',
        'color': '#FF5722',
      },
      {
        'key': 'reminder',
        'name': 'Service Reminder',
        'iconKey': 'reminder',
        'color': '#3F51B5',
      },
      {
        'key': 'offer',
        'name': 'Offers',
        'iconKey': 'offer',
        'color': '#E91E63',
      },
      {
        'key': 'account',
        'name': 'Account',
        'iconKey': 'account',
        'color': '#607D8B',
      },
      {
        'key': 'app',
        'name': 'App Issue',
        'iconKey': 'app',
        'color': '#795548',
      },
      {
        'key': 'other',
        'name': 'Other',
        'iconKey': 'help',
        'color': '#9E9E9E',
      },
    ];

    final batch = _firestore.batch();

    for (var i = 0; i < defaults.length; i++) {
      final item = defaults[i];

      final existsAlready = await exists(item['key']!);

      if (existsAlready) continue;

      final doc = _categoryCollection.doc();

      batch.set(doc, {
        'name': item['name'],
        'key': item['key'],
        'iconKey': item['iconKey'],
        'color': item['color'],
        'sortOrder': i + 1,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }
}