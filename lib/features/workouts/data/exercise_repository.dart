import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/di/providers.dart';
import '../../../core/utils/ids.dart';

abstract class ExerciseRepository {
  Stream<List<Exercise>> watchAll();
  Future<Exercise?> getById(String id);
  Future<Exercise> addCustom({
    required String name,
    required ExerciseCategory category,
    required MuscleGroup muscle,
    String? notes,
  });
}

class ExerciseRepositoryImpl implements ExerciseRepository {
  ExerciseRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Exercise>> watchAll() {
    return (_db.select(_db.exercises)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  @override
  Future<Exercise?> getById(String id) {
    return (_db.select(
      _db.exercises,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  @override
  Future<Exercise> addCustom({
    required String name,
    required ExerciseCategory category,
    required MuscleGroup muscle,
    String? notes,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = newId();
    await _db
        .into(_db.exercises)
        .insert(
          ExercisesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: name,
            category: category,
            primaryMuscle: muscle,
            isCustom: const Value(true),
            notes: Value(notes),
          ),
        );
    return (await getById(id))!;
  }
}

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => ExerciseRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final exercisesProvider = StreamProvider<List<Exercise>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watchAll(),
);
