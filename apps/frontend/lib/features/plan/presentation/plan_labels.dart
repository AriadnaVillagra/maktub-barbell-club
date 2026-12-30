import 'package:maktub_core/maktub_core.dart';

import '../domain/prescription_metrics.dart';

String planTypeLabel(PlanType type) => switch (type) {
  PlanType.regular => 'Regular',
  PlanType.test => 'RM',
  PlanType.history => 'Histórico',
};

String planVisibilityLabel(PlanVisibility v) => switch (v) {
  PlanVisibility.private => 'Privado',
  PlanVisibility.sharedReadOnly => 'Compartido para ver',
  PlanVisibility.sharedEditable => 'Compartido para editar',
};

/// What each visibility means for the other coaches of the club.
String planVisibilityDetail(PlanVisibility v) => switch (v) {
  PlanVisibility.private => 'Solo quien lo creó y los administradores del club lo ven.',
  PlanVisibility.sharedReadOnly =>
    'Los otros coaches lo ven, lo copian y lo asignan, pero no lo cambian.',
  PlanVisibility.sharedEditable =>
    'Los otros coaches también lo editan y lo publican. Eliminarlo y cambiar quién lo ve queda para quien lo '
    'creó y los administradores.',
};

String formatNumber(double v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : '$v'.replaceAll('.', ',');

/// One set as "10", "10 al 65 %", "10 con 12,5 kg", "10 con kg por atleta" or "Máx."; a cardio set without reps
/// by its targets, as "5000 m en 25:00".
String _setLabel(PlanSet s) {
  final cardio = cardioLabel(s);
  if (s.reps == null && !s.maxReps && cardio.isNotEmpty) return cardio;
  final reps = s.maxReps ? 'Máx.' : '${s.reps ?? '?'}';
  if (s.pct != null) return '$reps al ${formatNumber(s.pct!)} %';
  if (s.kg != null) return '$reps con ${formatNumber(s.kg!)} kg';
  if (s.byAthlete.values.any((l) => l.pct == null && l.kg != null)) return '$reps con kg por atleta';
  return reps;
}

/// A set's cardio targets, as "5000 m en 25:00 a 5:00/km, zona 2, 300 cal"; empty when it has none.
String cardioLabel(PlanSet s) {
  final main = [
    if (s.distanceM != null) '${formatNumber(s.distanceM!)} m',
    if (s.seconds != null) formatDuration(s.seconds!),
  ].join(' en ');
  return [
    [main, if (s.paceSecPerKm != null) 'a ${formatDuration(s.paceSecPerKm!)}/km'].where((t) => t.isNotEmpty).join(' '),
    if (s.zone != null) 'zona ${s.zone}',
    if (s.calories != null) '${formatNumber(s.calories!)} cal',
  ].where((t) => t.isNotEmpty).join(', ');
}

/// The sets as a coach writes them, with equal consecutive sets together: "3x10",
/// "1x8 al 65 %, 1x5 al 72,5 %, 2x3 al 80 %".
String setsSummary(List<PlanSet> sets) {
  final groups = <(int, String)>[];
  for (final label in sets.map(_setLabel)) {
    if (groups.isNotEmpty && groups.last.$2 == label) {
      groups.last = (groups.last.$1 + 1, label);
    } else {
      groups.add((1, label));
    }
  }
  return groups.map((g) => '${g.$1}x${g.$2}').join(', ');
}

/// "A, B y C", for a sentence.
String _namesList(List<String> names) =>
    names.length == 1 ? names.single : '${names.take(names.length - 1).join(', ')} y ${names.last}';

/// What a save says about the exercises it made weighted ([gained]) or could not ([failed]): one notice each, none when
/// both are empty.
List<String> gainedLoadNotices(List<String> gained, List<String> failed) => [
  if (gained.isNotEmpty)
    '${_namesList(gained)} ${gained.length == 1 ? 'ahora tiene' : 'ahora tienen'} peso',
  if (failed.isNotEmpty)
    'No se pudo guardar con peso: ${_namesList(failed)}. Se vuelve a intentar al guardar el plan.',
];
