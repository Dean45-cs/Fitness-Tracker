import '../database/tables.dart';

extension MealTypeLabel on MealType {
  String get label => switch (this) {
    MealType.breakfast => 'Frühstück',
    MealType.lunch => 'Mittagessen',
    MealType.dinner => 'Abendessen',
    MealType.snack => 'Snack',
  };
}

extension ExerciseCategoryLabel on ExerciseCategory {
  String get label => switch (this) {
    ExerciseCategory.barbell => 'Langhantel',
    ExerciseCategory.dumbbell => 'Kurzhantel',
    ExerciseCategory.machine => 'Maschine',
    ExerciseCategory.bodyweight => 'Körpergewicht',
    ExerciseCategory.cardio => 'Cardio',
  };
}

extension MuscleGroupLabel on MuscleGroup {
  String get label => switch (this) {
    MuscleGroup.chest => 'Brust',
    MuscleGroup.back => 'Rücken',
    MuscleGroup.legs => 'Beine',
    MuscleGroup.shoulders => 'Schultern',
    MuscleGroup.arms => 'Arme',
    MuscleGroup.core => 'Rumpf',
    MuscleGroup.fullBody => 'Ganzkörper',
    MuscleGroup.other => 'Sonstiges',
  };
}

extension ActivityTypeLabel on ActivityType {
  String get label => switch (this) {
    ActivityType.run => 'Lauf',
    ActivityType.ride => 'Radfahren',
    ActivityType.walk => 'Gehen',
    ActivityType.other => 'Sonstiges',
  };
}

extension BodyMetricTypeLabel on BodyMetricType {
  String get label => switch (this) {
    BodyMetricType.weight => 'Gewicht',
    BodyMetricType.bodyFat => 'Körperfett',
    BodyMetricType.waist => 'Taille',
    BodyMetricType.chest => 'Brust',
    BodyMetricType.arm => 'Arm',
    BodyMetricType.custom => 'Eigene',
  };

  String get unit => switch (this) {
    BodyMetricType.weight => 'kg',
    BodyMetricType.bodyFat => '%',
    BodyMetricType.waist => 'cm',
    BodyMetricType.chest => 'cm',
    BodyMetricType.arm => 'cm',
    BodyMetricType.custom => '',
  };
}
