class AlarmProgress {
  final double distance;
  final double
  accProgress; // Progreso hacia el siguiente tramo de desnivel (0.0 a 1.0)
  final double accDownProgress; // Progreso hacia el siguiente tramo de descenso
  final double cotaProgress; // Progreso hacia la siguiente cota (0.0 a 1.0)
  final double time;
  final double? fitaDistance;
  final double fitaProgress;

  const AlarmProgress({
    required this.distance,
    required this.accProgress,
    required this.accDownProgress,
    required this.cotaProgress,
    required this.time,
    this.fitaDistance,
    this.fitaProgress = 0.0,
  });
}
