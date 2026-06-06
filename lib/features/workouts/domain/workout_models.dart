/// Total training volume (Σ reps × weight) for one week.
class VolumePoint {
  const VolumePoint(this.weekStart, this.volume);

  final DateTime weekStart;
  final double volume;
}

/// Best logged set per exercise (by weight).
class PrRecord {
  const PrRecord({
    required this.exerciseName,
    required this.weight,
    required this.reps,
  });

  final String exerciseName;
  final double weight;
  final int reps;
}
