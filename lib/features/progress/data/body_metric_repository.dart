import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/ids.dart';

/// Body measurements over time (weight, body fat, ...).
abstract class BodyMetricRepository {
  Stream<List<BodyMetric>> watchByType(BodyMetricType type);
  Future<BodyMetric?> latest(BodyMetricType type);
  Future<void> add({
    required BodyMetricType type,
    required double value,
    String unit,
    DateTime? date,
  });
  Future<void> delete(String id);
}

class BodyMetricRepositoryImpl implements BodyMetricRepository {
  BodyMetricRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<BodyMetric>> watchByType(BodyMetricType type) {
    return (_db.select(_db.bodyMetrics)
          ..where((t) => t.type.equalsValue(type) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.day)]))
        .watch();
  }

  @override
  Future<BodyMetric?> latest(BodyMetricType type) {
    return (_db.select(_db.bodyMetrics)
          ..where((t) => t.type.equalsValue(type) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.day)])
          ..limit(1))
        .getSingleOrNull();
  }

  @override
  Future<void> add({
    required BodyMetricType type,
    required double value,
    String unit = 'kg',
    DateTime? date,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db
        .into(_db.bodyMetrics)
        .insert(
          BodyMetricsCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            day: Day.keyOf(date ?? DateTime.now()),
            type: type,
            value: value,
            unit: Value(unit),
          ),
        );
  }

  @override
  Future<void> delete(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (_db.update(_db.bodyMetrics)..where((t) => t.id.equals(id))).write(
      BodyMetricsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }
}

final bodyMetricRepositoryProvider = Provider<BodyMetricRepository>(
  (ref) => BodyMetricRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final weightSeriesProvider = StreamProvider<List<BodyMetric>>(
  (ref) => ref
      .watch(bodyMetricRepositoryProvider)
      .watchByType(BodyMetricType.weight),
);
