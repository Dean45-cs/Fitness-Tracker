import 'package:drift/native.dart';
import 'package:fitness_tracker/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('seeds the exercise library on creation', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final exercises = await db.select(db.exercises).get();
    expect(exercises, isNotEmpty);
  });
}
