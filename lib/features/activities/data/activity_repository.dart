import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/ids.dart';
import 'strava_service.dart';

abstract class ActivityRepository {
  Stream<List<Activity>> watchAll();
  Future<void> addManual({
    required ActivityType type,
    required String name,
    required double distanceM,
    required int durationS,
    DateTime? startedAt,
    double? calories,
  });
  Future<void> delete(String id);

  /// Imports recent Strava activities, skipping duplicates. Returns the number
  /// of newly imported activities.
  Future<int> importFromStrava();
}

class ActivityRepositoryImpl implements ActivityRepository {
  ActivityRepositoryImpl(this._db, this._strava);

  final AppDatabase _db;
  final StravaService _strava;

  @override
  Stream<List<Activity>> watchAll() {
    return (_db.select(_db.activities)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
        .watch();
  }

  @override
  Future<void> addManual({
    required ActivityType type,
    required String name,
    required double distanceM,
    required int durationS,
    DateTime? startedAt,
    double? calories,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db
        .into(_db.activities)
        .insert(
          ActivitiesCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            source: ActivitySource.manual,
            type: type,
            startedAt: (startedAt ?? DateTime.now()).millisecondsSinceEpoch,
            name: name,
            distanceM: Value(distanceM),
            durationS: Value(durationS),
            calories: Value(calories),
          ),
        );
  }

  @override
  Future<int> importFromStrava() async {
    final activities = await _strava.fetchActivities(perPage: 50);
    final now = DateTime.now().millisecondsSinceEpoch;
    var imported = 0;
    for (final a in activities) {
      final exists =
          await (_db.select(_db.activities)
                ..where(
                  (t) =>
                      t.source.equalsValue(ActivitySource.strava) &
                      t.externalId.equals(a.id),
                )
                ..limit(1))
              .getSingleOrNull();
      if (exists != null) continue;

      await _db
          .into(_db.activities)
          .insert(
            ActivitiesCompanion.insert(
              id: newId(),
              createdAt: now,
              updatedAt: now,
              source: ActivitySource.strava,
              type: a.type,
              startedAt: a.startedAt.millisecondsSinceEpoch,
              name: a.name,
              externalId: Value(a.id),
              distanceM: Value(a.distanceM),
              durationS: Value(a.durationS),
              elevationGainM: Value(a.elevationGainM),
              avgHr: Value(a.avgHr),
            ),
          );
      imported++;
    }
    return imported;
  }

  @override
  Future<void> delete(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (_db.update(_db.activities)..where((t) => t.id.equals(id))).write(
      ActivitiesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }
}

final stravaServiceProvider = Provider<StravaService>(
  (ref) => StravaService(
    ref.watch(secureStorageProvider),
    ref.watch(httpClientProvider),
  ),
);

final stravaConnectedProvider = FutureProvider<bool>(
  (ref) => ref.watch(stravaServiceProvider).isConnected(),
);

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepositoryImpl(
    ref.watch(appDatabaseProvider),
    ref.watch(stravaServiceProvider),
  ),
);

final activitiesProvider = StreamProvider<List<Activity>>(
  (ref) => ref.watch(activityRepositoryProvider).watchAll(),
);
