import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/ids.dart';

abstract class PlanRepository {
  Stream<List<WorkoutPlan>> watchPlans();
  Future<WorkoutPlan?> getById(String id);
  Future<WorkoutPlan> createPlan({required String name, String? description});
  Future<void> deletePlan(String id);
  Stream<List<PlanExercise>> watchPlanExercises(String planId);
  Future<List<PlanExercise>> planExercises(String planId);
  Future<void> addExercise({
    required String planId,
    required String exerciseId,
    int targetSets,
    int targetReps,
    double? targetWeight,
  });
  Future<void> removePlanExercise(String id);
}

class PlanRepositoryImpl implements PlanRepository {
  PlanRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<WorkoutPlan>> watchPlans() {
    return (_db.select(_db.workoutPlans)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .watch();
  }

  @override
  Future<WorkoutPlan?> getById(String id) {
    return (_db.select(
      _db.workoutPlans,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  @override
  Future<WorkoutPlan> createPlan({
    required String name,
    String? description,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = newId();
    await _db
        .into(_db.workoutPlans)
        .insert(
          WorkoutPlansCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: name,
            description: Value(description),
          ),
        );
    return (await getById(id))!;
  }

  @override
  Future<void> deletePlan(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (_db.update(_db.workoutPlans)..where((t) => t.id.equals(id))).write(
      WorkoutPlansCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }

  @override
  Stream<List<PlanExercise>> watchPlanExercises(String planId) {
    return (_db.select(_db.planExercises)
          ..where((t) => t.planId.equals(planId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .watch();
  }

  @override
  Future<List<PlanExercise>> planExercises(String planId) {
    return (_db.select(_db.planExercises)
          ..where((t) => t.planId.equals(planId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .get();
  }

  @override
  Future<void> addExercise({
    required String planId,
    required String exerciseId,
    int targetSets = 3,
    int targetReps = 10,
    double? targetWeight,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = await planExercises(planId);
    await _db
        .into(_db.planExercises)
        .insert(
          PlanExercisesCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            planId: planId,
            exerciseId: exerciseId,
            orderIndex: Value(existing.length),
            targetSets: Value(targetSets),
            targetReps: Value(targetReps),
            targetWeight: Value(targetWeight),
          ),
        );
  }

  @override
  Future<void> removePlanExercise(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (_db.update(_db.planExercises)..where((t) => t.id.equals(id))).write(
      PlanExercisesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  }
}

final planRepositoryProvider = Provider<PlanRepository>(
  (ref) => PlanRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final plansProvider = StreamProvider<List<WorkoutPlan>>(
  (ref) => ref.watch(planRepositoryProvider).watchPlans(),
);

final planExercisesProvider = StreamProvider.family<List<PlanExercise>, String>(
  (ref, planId) => ref.watch(planRepositoryProvider).watchPlanExercises(planId),
);
