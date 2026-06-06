import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/ids.dart';
import '../domain/nutrition_models.dart';

abstract class DiaryRepository {
  Stream<List<FoodDiaryEntry>> watchByDay(DateTime day);
  Stream<NutritionSummary> watchSummary(DateTime day);
  Stream<List<DayCalories>> watchCalorieTrend({int days});
  Future<void> addFromFood({
    required Food food,
    required MealType meal,
    required double quantityG,
    DateTime? day,
  });
  Future<void> addQuick({
    required String name,
    required MealType meal,
    required double calories,
    double protein,
    double carbs,
    double fat,
    DateTime? day,
  });
  Future<void> deleteEntry(String id);
}

class DiaryRepositoryImpl implements DiaryRepository {
  DiaryRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<FoodDiaryEntry>> watchByDay(DateTime day) {
    final key = Day.keyOf(day);
    return (_db.select(_db.foodDiaryEntries)
          ..where((t) => t.day.equals(key) & t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.asc(t.mealType),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
        .watch();
  }

  @override
  Stream<NutritionSummary> watchSummary(DateTime day) {
    return watchByDay(day).map((rows) {
      var cal = 0.0;
      var p = 0.0;
      var c = 0.0;
      var f = 0.0;
      for (final r in rows) {
        cal += r.calories;
        p += r.protein;
        c += r.carbs;
        f += r.fat;
      }
      return NutritionSummary(calories: cal, protein: p, carbs: c, fat: f);
    });
  }

  @override
  Stream<List<DayCalories>> watchCalorieTrend({int days = 30}) {
    final cutoff = Day.relative(-(days - 1));
    return (_db.select(_db.foodDiaryEntries)..where(
          (t) => t.day.isBiggerOrEqualValue(cutoff) & t.deletedAt.isNull(),
        ))
        .watch()
        .map((rows) {
          final byDay = <int, double>{};
          for (final r in rows) {
            byDay.update(
              r.day,
              (v) => v + r.calories,
              ifAbsent: () => r.calories,
            );
          }
          final list =
              byDay.entries
                  .map((e) => DayCalories(Day.toDate(e.key), e.value))
                  .toList()
                ..sort((a, b) => a.date.compareTo(b.date));
          return list;
        });
  }

  @override
  Future<void> addFromFood({
    required Food food,
    required MealType meal,
    required double quantityG,
    DateTime? day,
  }) {
    final factor = quantityG / 100.0;
    return _insert(
      foodId: food.id,
      meal: meal,
      day: day,
      name: food.name,
      quantityG: quantityG,
      calories: food.caloriesPer100g * factor,
      protein: food.proteinPer100g * factor,
      carbs: food.carbsPer100g * factor,
      fat: food.fatPer100g * factor,
    );
  }

  @override
  Future<void> addQuick({
    required String name,
    required MealType meal,
    required double calories,
    double protein = 0,
    double carbs = 0,
    double fat = 0,
    DateTime? day,
  }) {
    return _insert(
      meal: meal,
      day: day,
      name: name,
      quantityG: 0,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
    );
  }

  Future<void> _insert({
    required MealType meal,
    required String name,
    required double quantityG,
    required double calories,
    String? foodId,
    DateTime? day,
    double protein = 0,
    double carbs = 0,
    double fat = 0,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db
        .into(_db.foodDiaryEntries)
        .insert(
          FoodDiaryEntriesCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            day: Day.keyOf(day ?? DateTime.now()),
            mealType: meal,
            quantityG: quantityG,
            foodName: name,
            calories: calories,
            foodId: Value(foodId),
            protein: Value(protein),
            carbs: Value(carbs),
            fat: Value(fat),
          ),
        );
  }

  @override
  Future<void> deleteEntry(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (_db.update(
      _db.foodDiaryEntries,
    )..where((t) => t.id.equals(id))).write(
      FoodDiaryEntriesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }
}

final diaryRepositoryProvider = Provider<DiaryRepository>(
  (ref) => DiaryRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final diaryEntriesProvider =
    StreamProvider.family<List<FoodDiaryEntry>, DateTime>(
      (ref, day) => ref.watch(diaryRepositoryProvider).watchByDay(day),
    );

final diarySummaryProvider = StreamProvider.family<NutritionSummary, DateTime>(
  (ref, day) => ref.watch(diaryRepositoryProvider).watchSummary(day),
);

final calorieTrendProvider = StreamProvider<List<DayCalories>>(
  (ref) => ref.watch(diaryRepositoryProvider).watchCalorieTrend(),
);
