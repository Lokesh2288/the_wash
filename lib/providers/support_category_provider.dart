import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/support_category_model.dart';
import '../services/support_category_service.dart';

/// ---------------------------------------------------------------------------
/// Service Provider
/// ---------------------------------------------------------------------------

final supportCategoryServiceProvider =
Provider<SupportCategoryService>((ref) {
  return SupportCategoryService();
});

/// ---------------------------------------------------------------------------
/// Realtime Categories
/// ---------------------------------------------------------------------------

final supportCategoriesProvider =
StreamProvider<List<SupportCategoryModel>>((ref) {
  final service = ref.watch(supportCategoryServiceProvider);

  return service.watchCategories();
});

/// ---------------------------------------------------------------------------
/// One Time Categories
/// ---------------------------------------------------------------------------

final supportCategoriesFutureProvider =
FutureProvider<List<SupportCategoryModel>>((ref) {
  final service = ref.watch(supportCategoryServiceProvider);

  return service.getCategories();
});

/// ---------------------------------------------------------------------------
/// Selected Category
/// ---------------------------------------------------------------------------

final selectedSupportCategoryProvider =
StateProvider<SupportCategoryModel?>((ref) {
  return null;
});

/// ---------------------------------------------------------------------------
/// Selected Category Key
/// ---------------------------------------------------------------------------

final selectedSupportCategoryKeyProvider =
Provider<String?>((ref) {
  return ref
      .watch(selectedSupportCategoryProvider)
      ?.key;
});

/// ---------------------------------------------------------------------------
/// Category Count
/// ---------------------------------------------------------------------------

final supportCategoryCountProvider =
Provider<int>((ref) {
  final categories =
  ref.watch(supportCategoriesProvider);

  return categories.maybeWhen(
    data: (list) => list.length,
    orElse: () => 0,
  );
});

/// ---------------------------------------------------------------------------
/// Has Categories
/// ---------------------------------------------------------------------------

final hasSupportCategoriesProvider =
Provider<bool>((ref) {
  final categories =
  ref.watch(supportCategoriesProvider);

  return categories.maybeWhen(
    data: (list) => list.isNotEmpty,
    orElse: () => false,
  );
});

/// ---------------------------------------------------------------------------
/// Find Category By Key
/// ---------------------------------------------------------------------------

final supportCategoryByKeyProvider =
FutureProvider.family<
    SupportCategoryModel?,
    String>((ref, key) {
  final service =
  ref.watch(supportCategoryServiceProvider);

  return service.getCategoryByKey(key);
});

/// ---------------------------------------------------------------------------
/// Controller
/// ---------------------------------------------------------------------------

class SupportCategoryController extends StateNotifier<AsyncValue<void>> {
  SupportCategoryController(this._service,) : super(const AsyncData(null));

  final SupportCategoryService _service;

  Future<void> refresh() async {
    try {
      state = const AsyncLoading();

      await _service.getCategories();

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> seedDefaults() async {
    try {
      state = const AsyncLoading();

      await _service.seedDefaultCategories();

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> createCategory(SupportCategoryModel category,) async {
    try {
      state = const AsyncLoading();

      await _service.createCategory(category);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> updateCategory(SupportCategoryModel category,) async {
    try {
      state = const AsyncLoading();

      await _service.updateCategory(category);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> disableCategory(String id,) async {
    try {
      state = const AsyncLoading();

      await _service.disableCategory(id);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> enableCategory(String id,) async {
    try {
      state = const AsyncLoading();

      await _service.enableCategory(id);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> deleteCategory(String id,) async {
    try {
      state = const AsyncLoading();

      await _service.deleteCategory(id);

      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

/// ---------------------------------------------------------------------------
/// Controller Provider
/// ---------------------------------------------------------------------------

final supportCategoryControllerProvider =
StateNotifierProvider<
    SupportCategoryController,
    AsyncValue<void>>((ref) {
  return SupportCategoryController(
    ref.watch(supportCategoryServiceProvider),
  );
});