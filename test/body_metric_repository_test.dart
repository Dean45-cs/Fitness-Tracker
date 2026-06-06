import 'package:drift/native.dart';
import 'package:fitness_tracker/core/database/app_database.dart';
import 'package:fitness_tracker/core/database/tables.dart';
import 'package:fitness_tracker/features/progress/data/body_metric_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late BodyMetricRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = BodyMetricRepositoryImpl(db);
  });
  tearDown(() => db.close());

  test('latest returns the most recent value', () async {
    await repo.add(
      type: BodyMetricType.weight,
      value: 62,
      date: DateTime(2026, 1, 1),
    );
    await repo.add(
      type: BodyMetricType.weight,
      value: 63,
      date: DateTime(2026, 2, 1),
    );

    final latest = await repo.latest(BodyMetricType.weight);
    expect(latest?.value, 63);
  });

  test('watchByType returns values in chronological order', () async {
    await repo.add(
      type: BodyMetricType.weight,
      value: 62,
      date: DateTime(2026, 2, 1),
    );
    await repo.add(
      type: BodyMetricType.weight,
      value: 60,
      date: DateTime(2026, 1, 1),
    );

    final list = await repo.watchByType(BodyMetricType.weight).first;
    expect(list.map((e) => e.value).toList(), [60, 62]);
  });

  test('soft-deleted metrics are hidden', () async {
    await repo.add(type: BodyMetricType.weight, value: 62);
    final before = await repo.watchByType(BodyMetricType.weight).first;
    await repo.delete(before.single.id);

    final after = await repo.watchByType(BodyMetricType.weight).first;
    expect(after, isEmpty);
  });
}
