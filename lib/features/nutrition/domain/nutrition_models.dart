/// Aggregated macros for a single day.
class NutritionSummary {
  const NutritionSummary({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  static const empty = NutritionSummary(
    calories: 0,
    protein: 0,
    carbs: 0,
    fat: 0,
  );
}

/// A single point on the calorie-trend chart.
class DayCalories {
  const DayCalories(this.date, this.calories);

  final DateTime date;
  final double calories;
}
