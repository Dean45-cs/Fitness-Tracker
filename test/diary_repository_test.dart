import 'package:drift/native.dart';
import 'package:fitness_tracker/core/database/app_database.dart';
import 'package:fitness_tracker/core/database/tables.dart';
import 'package:fitness_tracker/features/nutrition/data/diary_repository.dart';
import 'package:fitness_tracker/features/nutrition/data/food_repository.dart';
import 'package:fitness_tracker/features/nutrition/data/off_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('quick entries accumulate into the daily summary', () async {
    final repo = DiaryRepositoryImpl(db);
    final day = DateTime(2026, 1, 1);
    await repo.addQuick(
      name: 'Apfel',
      meal: MealType.snack,
      calories: 100,
      day: day,
    );
    await repo.addQuick(
      name: 'Banane',
      meal: MealType.snack,
      calories: 150,
      carbs: 30,
      day: day,
    );

    final summary = await repo.watchSummary(day).first;
    expect(summary.calories, 250);
    expect(summary.carbs, 30);
  });

  test('addFromFood scales macros by quantity', () async {
    final offline = OffDataSource(
      MockClient((_) async => http.Response('', 404)),
    );
    final foodRepo = FoodRepositoryImpl(db, offline);
    final diaryRepo = DiaryRepositoryImpl(db);
    final day = DateTime(2026, 1, 1);

    final rice = await foodRepo.upsertCustom(
      name: 'Reis',
      caloriesPer100g: 130,
      carbsPer100g: 28,
    );
    await diaryRepo.addFromFood(
      food: rice,
      meal: MealType.lunch,
      quantityG: 200,
      day: day,
    );

    final summary = await diaryRepo.watchSummary(day).first;
    expect(summary.calories, 260);
    expect(summary.carbs, 56);
  });
}
