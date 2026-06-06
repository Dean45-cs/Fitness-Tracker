import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/ids.dart';
import '../domain/workout_models.dart';

abstract class SessionRepository {
  Future<WorkoutSession> startFromPlan(WorkoutPlan plan);
  Future<WorkoutSession> startEmpty({String name});
  Future<WorkoutSession?> getById(String id);
  Future<void> finish(String id);
  Stream<List<WorkoutSession>> watchHistory();
  Stream<List<SetLog>> watchSets(String sessionId);
  Future<void> logSet({
    required String sessionId,
    required String exerciseId,
    required int setIndex,
    required int reps,
    required double weight,
    double? rpe,
  });
  Future<void> deleteSet(String id);
  Stream<List<VolumePoint>> watchVolumeTrend({int weeks});
  Future<List<PrRecord>> personalRecords();
}

class SessionRepositoryImpl implements SessionRepository {
  SessionRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Future<WorkoutSession> startFromPlan(WorkoutPlan plan) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = newId();
    await _db
        .into(_db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: plan.name,
            startedAt: now,
            planId: Value(plan.id),
          ),
        );
    return (await getById(id))!;
  }

  @override
  Future<WorkoutSession> startEmpty({String name = 'Freies Training'}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = newId();
    await _db
        .into(_db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: name,
            startedAt: now,
          ),
        );
    return (await getById(id))!;
  }

  @override
  Future<WorkoutSession?> getById(String id) {
    return (_db.select(
      _db.workoutSessions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  @override
  Future<void> finish(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (_db.update(
      _db.workoutSessions,
    )..where((t) => t.id.equals(id))).write(
      WorkoutSessionsCompanion(
        endedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }

  @override
  Stream<List<WorkoutSession>> watchHistory() {
    return (_db.select(_db.workoutSessions)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
        .watch();
  }

  @override
  Stream<List<SetLog>> watchSets(String sessionId) {
    return (_db.select(_db.setLogs)
          ..where((t) => t.sessionId.equals(sessionId) & t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.asc(t.exerciseId),
            (t) => OrderingTerm.asc(t.setIndex),
          ]))
        .watch();
  }

  @override
  Future<void> logSet({
    required String sessionId,
    required String exerciseId,
    required int setIndex,
    required int reps,
    required double weight,
    double? rpe,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db
        .into(_db.setLogs)
        .insert(
          SetLogsCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            sessionId: sessionId,
            exerciseId: exerciseId,
            setIndex: setIndex,
            reps: reps,
            weight: weight,
            rpe: Value(rpe),
          ),
        );
  }

  @override
  Future<void> deleteSet(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (_db.update(_db.setLogs)..where((t) => t.id.equals(id))).write(
      SetLogsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }

  @override
  Stream<List<VolumePoint>> watchVolumeTrend({int weeks = 8}) {
    final cutoff = DateTime.now()
        .subtract(Duration(days: weeks * 7))
        .millisecondsSinceEpoch;
    final query =
        _db.select(_db.setLogs).join([
          innerJoin(
            _db.workoutSessions,
            _db.workoutSessions.id.equalsExp(_db.setLogs.sessionId),
          ),
        ])..where(
          _db.setLogs.deletedAt.isNull() &
              _db.workoutSessions.deletedAt.isNull() &
              _db.workoutSessions.startedAt.isBiggerOrEqualValue(cutoff),
        );

    return query.watch().map((rows) {
      final byWeek = <int, double>{};
      for (final row in rows) {
        final set = row.readTable(_db.setLogs);
        final session = row.readTable(_db.workoutSessions);
        final weekKey = _weekStartMs(session.startedAt);
        byWeek.update(
          weekKey,
          (v) => v + set.reps * set.weight,
          ifAbsent: () => set.reps * set.weight,
        );
      }
      final list =
          byWeek.entries
              .map(
                (e) => VolumePoint(
                  DateTime.fromMillisecondsSinceEpoch(e.key),
                  e.value,
                ),
              )
              .toList()
            ..sort((a, b) => a.weekStart.compareTo(b.weekStart));
      return list;
    });
  }

  @override
  Future<List<PrRecord>> personalRecords() async {
    final query =
        _db.select(_db.setLogs).join([
          innerJoin(
            _db.exercises,
            _db.exercises.id.equalsExp(_db.setLogs.exerciseId),
          ),
        ])..where(
          _db.setLogs.deletedAt.isNull() & _db.setLogs.completed.equals(true),
        );

    final rows = await query.get();
    final best = <String, PrRecord>{};
    for (final row in rows) {
      final set = row.readTable(_db.setLogs);
      final ex = row.readTable(_db.exercises);
      final current = best[ex.name];
      if (current == null || set.weight > current.weight) {
        best[ex.name] = PrRecord(
          exerciseName: ex.name,
          weight: set.weight,
          reps: set.reps,
        );
      }
    }
    return best.values.toList()..sort((a, b) => b.weight.compareTo(a.weight));
  }

  static int _weekStartMs(int startedAtMs) {
    final d = DateTime.fromMillisecondsSinceEpoch(startedAtMs);
    final monday = DateTime(
      d.year,
      d.month,
      d.day,
    ).subtract(Duration(days: d.weekday - 1));
    return monday.millisecondsSinceEpoch;
  }
}

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => SessionRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final sessionHistoryProvider = StreamProvider<List<WorkoutSession>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchHistory(),
);

final sessionSetsProvider = StreamProvider.family<List<SetLog>, String>(
  (ref, sessionId) => ref.watch(sessionRepositoryProvider).watchSets(sessionId),
);

final volumeTrendProvider = StreamProvider<List<VolumePoint>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchVolumeTrend(),
);

final personalRecordsProvider = FutureProvider<List<PrRecord>>(
  (ref) => ref.watch(sessionRepositoryProvider).personalRecords(),
);
