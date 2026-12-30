import 'fechas.dart';

/// Dónde cae una fecha dentro de las 4 semanas de un plan, desde la fecha de inicio de la asignación.
/// El plan no se repite: pasadas las 4 semanas queda en la última hasta que se asigne otro. Qué modelo de
/// semana toca lo decide la asignación del plan (semana 1..4 → modelo).
class UbicacionEnCiclo {
  const UbicacionEnCiclo({required this.ciclo, required this.semana});

  /// Antes del inicio, todo cae en la semana 1; después de la 4, en la 4. El ciclo es siempre 1.
  factory UbicacionEnCiclo.desdeFechas({required DateTime inicio, required DateTime fecha}) {
    final semanas = _semanasCorridas(inicio, fecha);
    return UbicacionEnCiclo(ciclo: 1, semana: semanas > 3 ? 4 : semanas + 1);
  }

  /// Como [UbicacionEnCiclo.desdeFechas], pero repitiendo las 4 semanas sin fin, como hacían los planes antes
  /// del 2026-12-30. Solo para importar historial de esa época.
  factory UbicacionEnCiclo.conRepeticion({required DateTime inicio, required DateTime fecha}) {
    final semanas = _semanasCorridas(inicio, fecha);
    return UbicacionEnCiclo(ciclo: semanas ~/ 4 + 1, semana: semanas % 4 + 1);
  }

  /// Si [fecha] es posterior a las 4 semanas de un plan que empezó en [inicio].
  static bool planTerminado({required DateTime inicio, required DateTime fecha}) =>
      _semanasCorridas(inicio, fecha) >= 4;

  static int _semanasCorridas(DateTime inicio, DateTime fecha) {
    final dias = soloFecha(fecha).difference(soloFecha(inicio)).inDays;
    return dias < 0 ? 0 : dias ~/ 7;
  }

  /// Siempre 1, salvo en lo registrado cuando los planes se repetían.
  final int ciclo;

  /// 1 a 4.
  final int semana;

  @override
  bool operator ==(Object other) => other is UbicacionEnCiclo && other.ciclo == ciclo && other.semana == semana;

  @override
  int get hashCode => Object.hash(ciclo, semana);

  @override
  String toString() => 'ciclo $ciclo, semana $semana';
}
