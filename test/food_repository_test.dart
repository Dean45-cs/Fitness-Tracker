import 'dart:convert';

import 'package:drift/native.dart';
import 'package:fitness_tracker/core/database/app_database.dart';
import 'package:fitness_tracker/features/nutrition/data/food_repository.dart';
import 'package:fitness_tracker/features/nutrition/data/off_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('barcode lookup maps Open Food Facts data and caches it', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'product': {
            'product_name': 'Cola',
            'brands': 'Beispiel',
            'nutriments': {
              'energy-kcal_100g': 42,
              'proteins_100g': 0,
              'carbohydrates_100g': 10.6,
              'fat_100g': 0,
            },
          },
        }),
        200,
      );
    });
    final repo = FoodRepositoryImpl(db, OffDataSource(client));

    final food = await repo.lookupByBarcode('5449000000996');
    expect(food, isNotNull);
    expect(food!.name, 'Cola');
    expect(food.caloriesPer100g, 42);

    // Cached for offline use.
    final cached = await db.select(db.foods).get();
    expect(cached.where((f) => f.barcode == '5449000000996'), isNotEmpty);
  });

  test('unknown barcode returns null', () async {
    final repo = FoodRepositoryImpl(
      db,
      OffDataSource(MockClient((_) async => http.Response('', 404))),
    );
    final food = await repo.lookupByBarcode('0000');
    expect(food, isNull);
  });
}
