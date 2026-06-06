import 'package:drift/native.dart';
import 'package:fitness_tracker/core/database/app_database.dart';
import 'package:fitness_tracker/features/workouts/data/exercise_repository.dart';
import 'package:fitness_tracker/features/workouts/data/plan_repository.dart';
import 'package:fitness_tracker/features/workouts/data/session_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('plan -> session -> set logging -> stats', () async {
    final planRepo = PlanRepositoryImpl(db);
    final exerciseRepo = ExerciseRepositoryImpl(db);
    final sessionRepo = SessionRepositoryImpl(db);

    final plan = await planRepo.createPlan(name: 'Push');
    final exercises = await exerciseRepo.watchAll().first;
    final bench = exercises.first;

    await planRepo.addExercise(
      planId: plan.id,
      exerciseId: bench.id,
      targetSets: 3,
      targetReps: 10,
    );
    expect((await planRepo.planExercises(plan.id)).length, 1);

    final session = await sessionRepo.startFromPlan(plan);
    await sessionRepo.logSet(
      sessionId: session.id,
      exerciseId: bench.id,
      setIndex: 1,
      reps: 10,
      weight: 50,
    );
    await sessionRepo.logSet(
      sessionId: session.id,
      exerciseId: bench.id,
      setIndex: 2,
      reps: 8,
      weight: 60,
    );

    final sets = await sessionRepo.watchSets(session.id).first;
    expect(sets.length, 2);

    final prs = await sessionRepo.personalRecords();
    expect(prs.first.weight, 60);

    final volume = await sessionRepo.watchVolumeTrend().first;
    expect(volume, isNotEmpty);
    // 10*50 + 8*60 = 980
    expect(volume.first.volume, 980);

    final history = await sessionRepo.watchHistory().first;
    expect(history.length, 1);
  });
}
