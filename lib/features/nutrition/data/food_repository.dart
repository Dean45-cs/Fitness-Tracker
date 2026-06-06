import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/ids.dart';
import 'off_data_source.dart';

abstract class FoodRepository {
  /// Cache-first barcode lookup: local cache → Open Food Facts → cache write.
  /// Returns null only if the product is unknown both locally and online.
  Future<Food?> lookupByBarcode(String barcode);
  Future<List<Food>> searchLocal(String query);
  Future<Food> upsertCustom({
    required String name,
    required double caloriesPer100g,
    String? brand,
    double proteinPer100g,
    double carbsPer100g,
    double fatPer100g,
    double? servingSizeG,
  });
  Future<Food?> getById(String id);
}

class FoodRepositoryImpl implements FoodRepository {
  FoodRepositoryImpl(this._db, this._off);

  final AppDatabase _db;
  final OffDataSource _off;

  static const _cacheTtlMs = 7 * 24 * 60 * 60 * 1000;

  @override
  Future<Food?> lookupByBarcode(String barcode) async {
    final cached =
        await (_db.select(_db.foods)
              ..where((t) => t.barcode.equals(barcode) & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    final now = DateTime.now().millisecondsSinceEpoch;
    final fresh = cached != null && now - cached.updatedAt < _cacheTtlMs;
    if (fresh) return cached;

    OffProduct? off;
    try {
      off = await _off.fetchByBarcode(barcode);
    } on Object {
      // Offline or parse error → fall back to any cached copy.
      return cached;
    }
    if (off == null) return cached;
    return _cacheOff(off, existingId: cached?.id);
  }

  Future<Food> _cacheOff(OffProduct off, {String? existingId}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = existingId ?? newId();
    await _db
        .into(_db.foods)
        .insertOnConflictUpdate(
          FoodsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: off.name,
            caloriesPer100g: off.caloriesPer100g,
            source: FoodSource.off,
            barcode: Value(off.barcode),
            brand: Value(off.brand),
            proteinPer100g: Value(off.proteinPer100g),
            carbsPer100g: Value(off.carbsPer100g),
            fatPer100g: Value(off.fatPer100g),
            servingSizeG: Value(off.servingSizeG),
            imageUrl: Value(off.imageUrl),
          ),
        );
    return (await getById(id))!;
  }

  @override
  Future<List<Food>> searchLocal(String query) {
    return (_db.select(_db.foods)
          ..where((t) => t.name.like('%$query%') & t.deletedAt.isNull())
          ..limit(50))
        .get();
  }

  @override
  Future<Food> upsertCustom({
    required String name,
    required double caloriesPer100g,
    String? brand,
    double proteinPer100g = 0,
    double carbsPer100g = 0,
    double fatPer100g = 0,
    double? servingSizeG,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = newId();
    await _db
        .into(_db.foods)
        .insert(
          FoodsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: name,
            caloriesPer100g: caloriesPer100g,
            source: FoodSource.custom,
            brand: Value(brand),
            proteinPer100g: Value(proteinPer100g),
            carbsPer100g: Value(carbsPer100g),
            fatPer100g: Value(fatPer100g),
            servingSizeG: Value(servingSizeG),
          ),
        );
    return (await getById(id))!;
  }

  @override
  Future<Food?> getById(String id) {
    return (_db.select(
      _db.foods,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }
}

final offDataSourceProvider = Provider<OffDataSource>(
  (ref) => OffDataSource(ref.watch(httpClientProvider)),
);

final foodRepositoryProvider = Provider<FoodRepository>(
  (ref) => FoodRepositoryImpl(
    ref.watch(appDatabaseProvider),
    ref.watch(offDataSourceProvider),
  ),
);
