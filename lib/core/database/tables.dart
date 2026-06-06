import 'package:drift/drift.dart';

/// Columns shared by every user-data table.
///
/// They make each row ready for a future cloud sync without a schema rewrite:
/// a client-side UUID primary key, audit timestamps, a [dirty] flag (set on
/// every local mutation, cleared once pushed), and a [deletedAt] tombstone for
/// soft deletes so deletions also propagate. [remoteId] is reserved for the
/// server id once a backend exists.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
  IntColumn get deletedAt => integer().nullable()();
  TextColumn get remoteId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

enum FoodSource { off, custom, manual }

enum MealType { breakfast, lunch, dinner, snack }

enum ExerciseCategory { barbell, dumbbell, machine, bodyweight, cardio }

enum MuscleGroup { chest, back, legs, shoulders, arms, core, fullBody, other }

enum ActivitySource { strava, manual, gpsFuture }

enum ActivityType { run, ride, walk, other }

enum BodyMetricType { weight, bodyFat, waist, chest, arm, custom }

/// Cached Open Food Facts products plus user-created custom foods.
@DataClassName('Food')
class Foods extends Table with SyncColumns {
  TextColumn get barcode => text().nullable()();
  TextColumn get name => text()();
  TextColumn get brand => text().nullable()();
  RealColumn get caloriesPer100g => real()();
  RealColumn get proteinPer100g => real().withDefault(const Constant(0))();
  RealColumn get carbsPer100g => real().withDefault(const Constant(0))();
  RealColumn get fatPer100g => real().withDefault(const Constant(0))();
  RealColumn get servingSizeG => real().nullable()();
  IntColumn get source => intEnum<FoodSource>()();
  TextColumn get imageUrl => text().nullable()();
}

/// A logged food in the daily diary. Macros are snapshotted at log time so
/// editing/deleting the cached food later never corrupts history.
@DataClassName('FoodDiaryEntry')
class FoodDiaryEntries extends Table with SyncColumns {
  TextColumn get foodId => text().nullable()();
  IntColumn get day => integer()();
  IntColumn get mealType => intEnum<MealType>()();
  RealColumn get quantityG => real()();
  TextColumn get foodName => text()();
  RealColumn get calories => real()();
  RealColumn get protein => real().withDefault(const Constant(0))();
  RealColumn get carbs => real().withDefault(const Constant(0))();
  RealColumn get fat => real().withDefault(const Constant(0))();
}

/// The exercise library (seeded defaults + user customs).
@DataClassName('Exercise')
class Exercises extends Table with SyncColumns {
  TextColumn get name => text()();
  IntColumn get category => intEnum<ExerciseCategory>()();
  IntColumn get primaryMuscle => intEnum<MuscleGroup>()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().nullable()();
}

/// A reusable training plan / routine.
@DataClassName('WorkoutPlan')
class WorkoutPlans extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
}

/// Ordered exercises that make up a plan, with target sets/reps/weight.
@DataClassName('PlanExercise')
class PlanExercises extends Table with SyncColumns {
  TextColumn get planId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  IntColumn get targetSets => integer().withDefault(const Constant(3))();
  IntColumn get targetReps => integer().withDefault(const Constant(10))();
  RealColumn get targetWeight => real().nullable()();
  IntColumn get restSeconds => integer().nullable()();
}

/// A single workout session (started from a plan or ad-hoc).
@DataClassName('WorkoutSession')
class WorkoutSessions extends Table with SyncColumns {
  TextColumn get planId => text().nullable()();
  TextColumn get name => text()();
  IntColumn get startedAt => integer()();
  IntColumn get endedAt => integer().nullable()();
  TextColumn get notes => text().nullable()();
}

/// One logged set within a session.
@DataClassName('SetLog')
class SetLogs extends Table with SyncColumns {
  TextColumn get sessionId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get setIndex => integer()();
  IntColumn get reps => integer()();
  RealColumn get weight => real()();
  BoolColumn get isWarmup => boolean().withDefault(const Constant(false))();
  RealColumn get rpe => real().nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(true))();
}

/// Cardio activities: imported from Strava or entered manually.
@DataClassName('Activity')
class Activities extends Table with SyncColumns {
  IntColumn get source => intEnum<ActivitySource>()();
  TextColumn get externalId => text().nullable()();
  IntColumn get type => intEnum<ActivityType>()();
  IntColumn get startedAt => integer()();
  RealColumn get distanceM => real().withDefault(const Constant(0))();
  IntColumn get durationS => integer().withDefault(const Constant(0))();
  RealColumn get elevationGainM => real().nullable()();
  IntColumn get avgHr => integer().nullable()();
  RealColumn get calories => real().nullable()();
  TextColumn get name => text()();
  TextColumn get polyline => text().nullable()();
}

/// Body measurements over time (weight, body fat, circumferences, ...).
@DataClassName('BodyMetric')
class BodyMetrics extends Table with SyncColumns {
  IntColumn get day => integer()();
  IntColumn get type => intEnum<BodyMetricType>()();
  RealColumn get value => real()();
  TextColumn get unit => text().withDefault(const Constant('kg'))();
}
