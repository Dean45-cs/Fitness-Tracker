import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../utils/ids.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The local SQLite database (via Drift).
///
/// Pass a custom [executor] (e.g. `NativeDatabase.memory()`) in tests; in the
/// app it opens an on-device file via `drift_flutter`.
@DriftDatabase(
  tables: [
    Foods,
    FoodDiaryEntries,
    Exercises,
    WorkoutPlans,
    PlanExercises,
    WorkoutSessions,
    SetLogs,
    Activities,
    BodyMetrics,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'fitness_tracker'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // Future migrations: bump [schemaVersion] and handle steps here.
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      if (details.wasCreated) {
        await _seedExercises();
      }
    },
  );

  /// Inserts a starter exercise library on first launch.
  Future<void> _seedExercises() async {
    const seeds = <_SeedExercise>[
      _SeedExercise('Bankdrücken', ExerciseCategory.barbell, MuscleGroup.chest),
      _SeedExercise('Kniebeuge', ExerciseCategory.barbell, MuscleGroup.legs),
      _SeedExercise('Kreuzheben', ExerciseCategory.barbell, MuscleGroup.back),
      _SeedExercise(
        'Schulterdrücken',
        ExerciseCategory.barbell,
        MuscleGroup.shoulders,
      ),
      _SeedExercise(
        'Langhantelrudern',
        ExerciseCategory.barbell,
        MuscleGroup.back,
      ),
      _SeedExercise('Klimmzug', ExerciseCategory.bodyweight, MuscleGroup.back),
      _SeedExercise(
        'Liegestütz',
        ExerciseCategory.bodyweight,
        MuscleGroup.chest,
      ),
      _SeedExercise('Dips', ExerciseCategory.bodyweight, MuscleGroup.arms),
      _SeedExercise(
        'Bizeps-Curls',
        ExerciseCategory.dumbbell,
        MuscleGroup.arms,
      ),
      _SeedExercise(
        'Trizepsdrücken',
        ExerciseCategory.machine,
        MuscleGroup.arms,
      ),
      _SeedExercise('Beinpresse', ExerciseCategory.machine, MuscleGroup.legs),
      _SeedExercise('Latzug', ExerciseCategory.machine, MuscleGroup.back),
      _SeedExercise('Plank', ExerciseCategory.bodyweight, MuscleGroup.core),
      _SeedExercise('Crunches', ExerciseCategory.bodyweight, MuscleGroup.core),
      _SeedExercise('Laufband', ExerciseCategory.cardio, MuscleGroup.fullBody),
    ];

    final now = DateTime.now().millisecondsSinceEpoch;
    await batch((b) {
      for (final s in seeds) {
        b.insert(
          exercises,
          ExercisesCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            name: s.name,
            category: s.category,
            primaryMuscle: s.muscle,
          ),
        );
      }
    });
  }
}

class _SeedExercise {
  const _SeedExercise(this.name, this.category, this.muscle);

  final String name;
  final ExerciseCategory category;
  final MuscleGroup muscle;
}
