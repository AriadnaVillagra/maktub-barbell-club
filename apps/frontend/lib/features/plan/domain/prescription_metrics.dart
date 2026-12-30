import 'package:maktub_core/maktub_core.dart';

import 'load_promotion.dart';

/// Metrics whose target a cardio set sets instead of reps and load, in the order the editor shows them.
const cardioMetrics = [
  Metric.time,
  Metric.distance,
  Metric.pace,
  Metric.heartRateZone,
  Metric.calories,
];

/// The cardio metrics [exercise] measures, in [cardioMetrics] order.
List<Metric> cardioMetricsOf(Exercise exercise) => [
  for (final m in cardioMetrics)
    if (exercise.metrics.contains(m)) m,
];

/// Whether [exercise] is in the base stretching category: its prescription names the muscles to stretch.
bool isStretching(Exercise exercise) => exercise.categoryIds.contains(stretchingCategoryId);

/// Whether a set of [exercise] asks for reps: when it measures them, or when it measures nothing else.
bool asksReps(Exercise? exercise) =>
    exercise == null || exercise.metrics.contains(Metric.reps) || cardioMetricsOf(exercise).isEmpty;

/// Whether planning [exercise] offers the % and kg that make it weighted (Ari, 2026-11-21): only an exercise without
/// weight that is counted in reps, not a cardio or stretching one.
bool offersLoadTo(Exercise exercise) =>
    !isWeighted(exercise) && !isStretching(exercise) && cardioMetricsOf(exercise).isEmpty;

/// [set]'s target in cardio [metric]: seconds for time, meters for distance, seconds per km for pace.
num? cardioTargetOf(PlanSet set, Metric metric) => switch (metric) {
  Metric.time => set.seconds,
  Metric.distance => set.distanceM,
  Metric.pace => set.paceSecPerKm,
  Metric.heartRateZone => set.zone,
  Metric.calories => set.calories,
  _ => null,
};

/// [set] with its target in cardio [metric] replaced by [value] (null clears it); every other field is kept.
PlanSet setWithCardioTarget(PlanSet set, Metric metric, num? value) => PlanSet(
  reps: set.reps,
  maxReps: set.maxReps,
  pct: set.pct,
  kg: set.kg,
  seconds: metric == Metric.time ? value?.toInt() : set.seconds,
  distanceM: metric == Metric.distance ? value?.toDouble() : set.distanceM,
  pctOfMark: set.pctOfMark,
  paceSecPerKm: metric == Metric.pace ? value?.toDouble() : set.paceSecPerKm,
  pacePct: set.pacePct,
  zone: metric == Metric.heartRateZone ? value?.toInt() : set.zone,
  calories: metric == Metric.calories ? value?.toDouble() : set.calories,
  attempt: set.attempt,
  byAthlete: set.byAthlete,
);

/// "mm:ss" (or a bare number of minutes) as seconds; null when blank or not a duration.
int? parseTypedDuration(String text) {
  final t = text.trim();
  if (t.isEmpty) return null;
  final parts = t.split(':');
  if (parts.length == 1) return switch (int.tryParse(parts.single)) { null => null, final min => min * 60 };
  final (min, sec) = (int.tryParse(parts[0].isEmpty ? '0' : parts[0]), int.tryParse(parts[1].isEmpty ? '0' : parts[1]));
  if (parts.length != 2 || min == null || sec == null || sec >= 60) return null;
  return min * 60 + sec;
}

/// [seconds] as "m:ss".
String formatDuration(num seconds) {
  final total = seconds.round();
  return '${total ~/ 60}:${'${total % 60}'.padLeft(2, '0')}';
}
