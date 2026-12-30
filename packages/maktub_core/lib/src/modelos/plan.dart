/// Plan (F5; docs/diseno.md, "Plan y asignación", "Métricas de un ejercicio" and "Cómo se recorre un bloque").
///
/// A plan has up to a handful of week models (A, B, C...) and a 4-position assignment that says which
/// week model each week of the cycle uses. A week model is 1 to 7 days; a day is an ordered list of
/// blocks; a block is an ordered list of prescriptions; a prescription is an exercise plus its sets,
/// one by one. Assigning a plan to a group of athletes is a different document (E6).
///
/// Identifiers are English; the wire (JSON keys and enum values) stays Spanish like the other contracts.
/// Models never throw on a structurally invalid plan (empty days, missing exercise...): a draft must be
/// representable, and `validatePlan` returns every problem. `fromJson` only throws on malformed JSON
/// (wrong types, unknown enum values).
library;

import 'dart:convert';

import 'base.dart';
import 'cable.dart';
import 'json.dart';

/// Number of weeks in a plan: the assignment always has this many positions.
const planCycleWeeks = 4;

/// A week model has between [minDaysPerWeek] and [maxDaysPerWeek] days.
const minDaysPerWeek = 1;
const maxDaysPerWeek = 7;

/// Regular plans train; test plans produce new references. Both last four weeks, without repeating (diseno, "Planes de test").
/// History plans are rebuilt from what was recorded before the app (the E8 import): they are never assigned
/// again and may lack the % or reps the old record never had ([historyPlanAccepts]).
enum PlanType implements ConCable {
  regular('regular'),
  test('test'),
  history('historico');

  const PlanType(this.cable);
  @override
  final String cable;

  static PlanType deCable(Object? v) => desdeCable(values, v, 'Tipo de plan');
}

/// Who else, among the club's coaches, reaches a plan (pedido de Ari, 2026-11-19). The one who created it
/// (`auditoria.creadoPor`) and the club admins always reach it whole; the rule is `planAccess`.
enum PlanVisibility implements ConCable {
  /// Only its creator and the club admins see it. The default, also for plans saved before the field existed.
  private('privado'),

  /// Every coach of the club sees it and can copy or assign it, but only its creator and the admins change it.
  sharedReadOnly('compartido_lectura'),

  /// Every coach of the club sees it and changes it. Deleting it and changing who sees it stay with its creator
  /// and the admins.
  sharedEditable('compartido_edicion');

  const PlanVisibility(this.cable);
  @override
  final String cable;

  static PlanVisibility deCable(Object? v) => desdeCable(values, v, 'Visibilidad del plan');
}

/// How a block is walked (diseno, "Cómo se recorre un bloque"). M1 only runs [sequential].
enum ExecutionMode implements ConCable {
  /// All the sets of exercise 1, then all of exercise 2...
  sequential('secuencial'),

  /// Set 1 of each exercise, then set 2 of each...
  circuit('circuito'),

  /// Driven by a timer: AMRAP, EMOM, tabata, for time, intervals.
  timed('por_tiempo');

  const ExecutionMode(this.cable);
  @override
  final String cable;

  static ExecutionMode deCable(Object? v) =>
      desdeCable(values, v, 'Modo de ejecución');
}

/// How the athletes share a block. It is the plan's default; it can change live during the session.
enum AthleteMode implements ConCable {
  /// Everybody does the same step at once.
  simultaneous('simultaneo'),

  /// One athlete after the other; one's rest is the other's turn.
  turns('por_turnos');

  const AthleteMode(this.cable);
  @override
  final String cable;

  static AthleteMode deCable(Object? v) =>
      desdeCable(values, v, 'Modo de atletas');
}

Auditoria _auditoria(Object? v) =>
    Auditoria.fromJson((v as Map).cast<String, dynamic>());

/// One set with its targets. Each field is a target in one of the exercise's metrics (diseno, "Métricas de un
/// ejercicio"); a set normally fills only the ones its exercise measures. Nothing here is a result: what the
/// athlete did is recorded in the session.
/// One athlete's load for a set, frozen when the coach planned it (E5.16): the % of their RM and the kilos, worked
/// out from whichever the coach typed with the RM they had then. In a set in kilos of a plan for several athletes,
/// the kilos the coach typed for that athlete, without % (`athlete_kg.dart`). In a set by % of a plan for several
/// athletes, the kilos the coach typed by hand for that athlete ([manualKg], Ari 2026-11-21) with the % of their RM
/// they amount to (none without an RM).
class AthleteSetLoad {
  const AthleteSetLoad({this.pct, this.kg, this.manualKg = false});

  final double? pct;
  final double? kg;

  /// Whether the coach typed [kg] by hand for this athlete in a set by %, instead of it being worked out from the
  /// set's % or kilos. The session proposes them with the day's adjustment, like any frozen kilos, even without a %.
  final bool manualKg;

  factory AthleteSetLoad.fromJson(Json j) => AthleteSetLoad(
    pct: numOpcional(j['pct']),
    kg: numOpcional(j['kilos']),
    manualKg: j['kilosManual'] == true,
  );

  Json toJson() => sinNulos({'pct': pct, 'kilos': kg, 'kilosManual': manualKg ? true : null});

  @override
  bool operator ==(Object other) =>
      other is AthleteSetLoad && other.pct == pct && other.kg == kg && other.manualKg == manualKg;

  @override
  int get hashCode => Object.hash(pct, kg, manualKg);

  @override
  String toString() => 'AthleteSetLoad($pct %, $kg kg${manualKg ? ', a mano' : ''})';
}

class PlanSet {
  const PlanSet({
    this.reps,
    this.maxReps = false,
    this.pct,
    this.kg,
    this.seconds,
    this.distanceM,
    this.pctOfMark,
    this.paceSecPerKm,
    this.pacePct,
    this.zone,
    this.calories,
    this.attempt,
    this.byAthlete = const {},
  });

  /// Target repetitions.
  final int? reps;

  /// "Max." instead of a number of reps.
  final bool maxReps;

  /// Percent of the RM the load is prescribed on (80 = 80 %). Before the athlete's work factor.
  final double? pct;

  /// Fixed kilos per athlete, or the ballast of a bodyweight exercise.
  final double? kg;

  /// Target duration, in seconds.
  final int? seconds;

  /// Target distance, in meters.
  final double? distanceM;

  /// Percent of the athlete's time or distance mark (100 = the mark itself).
  final double? pctOfMark;

  /// Absolute pace, in seconds per kilometer.
  final double? paceSecPerKm;

  /// Pace relative to the athlete's reference pace (100 = the same).
  final double? pacePct;

  /// Heart rate zone.
  final int? zone;
  final double? calories;

  /// 1, 2 or 3 for the opening, second and third attempt of a tournament-style test. Its weight is chosen
  /// live, so [kg] stays null. Null for every other set.
  final int? attempt;

  /// Each athlete's % and kilos, by athlete id, frozen when planned (E5.16), or only their kilos in a set in kilos of a
  /// plan for several athletes, which then has no [kg] (`athlete_kg.dart`). The session proposes these kilos to an
  /// athlete who has them; the others go by [pct] and [kg]. Empty in sets planned before it existed.
  final Map<String, AthleteSetLoad> byAthlete;

  factory PlanSet.fromJson(Json j) => PlanSet(
    reps: enteroOpcional(j['reps']),
    maxReps: j['repsMax'] == true,
    pct: numOpcional(j['pct']),
    kg: numOpcional(j['kilos']),
    seconds: enteroOpcional(j['segundos']),
    distanceM: numOpcional(j['distanciaM']),
    pctOfMark: numOpcional(j['pctMarca']),
    paceSecPerKm: numOpcional(j['ritmoSegKm']),
    pacePct: numOpcional(j['ritmoPct']),
    zone: enteroOpcional(j['zona']),
    calories: numOpcional(j['calorias']),
    attempt: enteroOpcional(j['intento']),
    byAthlete: {
      for (final e in ((j['porAtleta'] as Map?) ?? const {}).entries)
        '${e.key}': AthleteSetLoad.fromJson((e.value as Map).cast<String, dynamic>()),
    },
  );

  Json toJson() => sinNulos({
    'reps': reps,
    'repsMax': maxReps ? true : null,
    'pct': pct,
    'kilos': kg,
    'segundos': seconds,
    'distanciaM': distanceM,
    'pctMarca': pctOfMark,
    'ritmoSegKm': paceSecPerKm,
    'ritmoPct': pacePct,
    'zona': zone,
    'calorias': calories,
    'intento': attempt,
    'porAtleta': byAthlete.isEmpty ? null : {for (final e in byAthlete.entries) e.key: e.value.toJson()},
  });
}

/// [Prescription.timerId] that turns the timer off for that exercise, instead of inheriting the block's (or the
/// WoD's). Not a timer of the catalog: nothing resolves it, so marking a set starts nothing.
const noTimerId = 'ninguno';

/// An exercise with its sets, one by one (a ramp is just sets that differ).
class Prescription {
  const Prescription({
    this.exerciseId,
    this.sets = const [],
    this.note,
    this.timerId,
    this.barKg,
    this.muscleGroupIds = const [],
  });

  /// Null while the coach has not chosen one (a draft); a saved plan always has it.
  final String? exerciseId;
  final List<PlanSet> sets;

  /// Free text (note / RPE); never interpreted.
  final String? note;

  /// Own timer; replaces the block's default rest timer. Null inherits the block's; [noTimerId] means none.
  final String? timerId;

  /// Bar for this prescription, in kg. Replaces the exercise's `barKg` when present; null means use the
  /// exercise's. Positive when present.
  final double? barKg;

  /// Muscle groups to stretch, chosen when planning a stretching exercise. Empty for every other one.
  final List<String> muscleGroupIds;

  factory Prescription.fromJson(Json j) => Prescription(
    exerciseId: textoOpcional(j['ejercicioId']),
    sets: [for (final s in listaJson(j['series'])) PlanSet.fromJson(s)],
    note: textoOpcional(j['nota']),
    timerId: textoOpcional(j['temporizadorId']),
    barKg: numOpcional(j['barraKg']),
    muscleGroupIds: [for (final id in (j['gruposMusculares'] as List? ?? const [])) '$id'],
  );

  Json toJson() => sinNulos({
    'ejercicioId': exerciseId,
    'series': [for (final s in sets) s.toJson()],
    'nota': note,
    'temporizadorId': timerId,
    'barraKg': barKg,
    'gruposMusculares': muscleGroupIds.isEmpty ? null : muscleGroupIds,
  });
}

/// A named group of prescriptions with a category that filters which exercises it admits.
class PlanBlock {
  const PlanBlock({
    required this.name,
    this.categoryId,
    this.executionMode = ExecutionMode.sequential,
    this.athleteMode = AthleteMode.simultaneous,
    this.timerId,
    this.note,
    this.prescriptions = const [],
  });

  final String name;

  /// Id of a catalog `Category`. Null while it is a draft; a saved plan always has it.
  final String? categoryId;
  final ExecutionMode executionMode;

  /// The plan's default; changed live in the session.
  final AthleteMode athleteMode;

  /// Default rest timer of the block, or the block's own timer when [executionMode] is `timed`.
  final String? timerId;

  /// Free text for the whole block (a WoD's description lands here); never interpreted. Plans saved before it
  /// existed have none.
  final String? note;
  final List<Prescription> prescriptions;

  factory PlanBlock.fromJson(Json j) => PlanBlock(
    name: '${j['nombre'] ?? ''}',
    categoryId: textoOpcional(j['categoriaId']),
    executionMode: j['modoEjecucion'] == null
        ? ExecutionMode.sequential
        : ExecutionMode.deCable(j['modoEjecucion']),
    athleteMode: j['modoAtletas'] == null
        ? AthleteMode.simultaneous
        : AthleteMode.deCable(j['modoAtletas']),
    timerId: textoOpcional(j['temporizadorId']),
    note: textoOpcional(j['nota']),
    prescriptions: [
      for (final p in listaJson(j['prescripciones'])) Prescription.fromJson(p),
    ],
  );

  Json toJson() => sinNulos({
    'nombre': name,
    'categoriaId': categoryId,
    'modoEjecucion': executionMode.cable,
    'modoAtletas': athleteMode.cable,
    'temporizadorId': timerId,
    'nota': note,
    'prescripciones': [for (final p in prescriptions) p.toJson()],
  });
}

/// A training day: optional name plus an ordered list of blocks.
class PlanDay {
  const PlanDay({this.name, this.blocks = const []});

  final String? name;
  final List<PlanBlock> blocks;

  factory PlanDay.fromJson(Json j) => PlanDay(
    name: textoOpcional(j['nombre']),
    blocks: [for (final b in listaJson(j['bloques'])) PlanBlock.fromJson(b)],
  );

  Json toJson() => sinNulos({
    'nombre': name,
    'bloques': [for (final b in blocks) b.toJson()],
  });
}

/// A week model ("A", "B"...): a name plus 1 to 7 days. [id] is unique inside its plan and is what the
/// assignment points to.
class WeekModel {
  const WeekModel({required this.id, required this.name, this.days = const []});

  final String id;
  final String name;
  final List<PlanDay> days;

  factory WeekModel.fromJson(Json j) => WeekModel(
    id: '${j['id']}',
    name: '${j['nombre'] ?? ''}',
    days: [for (final d in listaJson(j['dias'])) PlanDay.fromJson(d)],
  );

  Json toJson() => {
    'id': id,
    'nombre': name,
    'dias': [for (final d in days) d.toJson()],
  };
}

/// The last published version of a plan (E5.14): the part athletes see. It is a copy of the week models and the
/// assignment taken when the coach published, plus when and by whom. Saving a plan never touches it; only
/// publishing replaces it. The name and type are not part of it.
class PublishedPlan {
  const PublishedPlan({
    this.weekModels = const [],
    this.weekAssignment = const [],
    required this.publishedAt,
    required this.publishedBy,
  });

  final List<WeekModel> weekModels;
  final List<String> weekAssignment;

  /// UTC instant of the publication.
  final DateTime publishedAt;

  /// User id of the coach who published.
  final String publishedBy;

  /// The week model of the 1-based [week] of the cycle, like [Plan.weekModelOf].
  WeekModel? weekModelOf(int week) {
    if (week < 1 || week > weekAssignment.length) return null;
    final id = weekAssignment[week - 1];
    for (final m in weekModels) {
      if (m.id == id) return m;
    }
    return null;
  }

  factory PublishedPlan.fromJson(Json j) => PublishedPlan(
    weekModels: [
      for (final m in listaJson(j['modelosSemana'])) WeekModel.fromJson(m),
    ],
    weekAssignment: [
      for (final e in (j['asignacion'] as List? ?? const [])) '$e',
    ],
    publishedAt: DateTime.parse('${j['publicadoEn']}').toUtc(),
    publishedBy: '${j['publicadoPor']}',
  );

  Json toJson() => {
    'modelosSemana': [for (final m in weekModels) m.toJson()],
    'asignacion': weekAssignment,
    'publicadoEn': publishedAt.toUtc().toIso8601String(),
    'publicadoPor': publishedBy,
  };
}

/// A plan: week models plus the 4-position assignment (`weekAssignment[0]` is the week model of week 1).
/// A model can repeat (`A, B, B, A`). The plan repeats in identical cycles; the cycle number lives in the
/// session record, not here.
class Plan implements DelClub {
  const Plan({
    required this.id,
    required this.clubId,
    required this.name,
    this.type = PlanType.regular,
    this.weekModels = const [],
    this.weekAssignment = const [],
    this.published,
    this.past = false,
    this.visibility = PlanVisibility.private,
    required this.auditoria,
  });

  final String id;
  @override
  final String clubId;
  final String name;
  final PlanType type;

  /// Set by the coach when the plan is no longer in use, so the plans list shows it under "Pasados".
  /// A [PlanType.history] plan is always past ([isPast]). It does not count as a content change.
  final bool past;

  /// Whether the plans list shows this plan under "Pasados".
  bool get isPast => past || type == PlanType.history;

  /// Which other coaches of the club reach this plan ([PlanVisibility]). Not a content change.
  final PlanVisibility visibility;

  final List<WeekModel> weekModels;

  /// Ids of [weekModels], one per week of the cycle. Must have [planCycleWeeks] entries.
  final List<String> weekAssignment;

  /// What the athletes see; null while the plan was never published. The saved week models and assignment
  /// above are the coach's draft.
  final PublishedPlan? published;
  final Auditoria auditoria;

  /// True when the saved content (week models and assignment, compared through their JSON form) differs
  /// from the published copy, or there is none. Name and type do not count.
  bool get hasUnpublishedChanges {
    final p = published;
    if (p == null) return true;
    return jsonEncode([
          for (final m in weekModels) m.toJson(),
          weekAssignment,
        ]) !=
        jsonEncode([for (final m in p.weekModels) m.toJson(), p.weekAssignment]);
  }

  /// The week model of the 1-based [week] of the cycle, or null if the assignment does not cover it
  /// or points to a model that does not exist.
  WeekModel? weekModelOf(int week) {
    if (week < 1 || week > weekAssignment.length) return null;
    final id = weekAssignment[week - 1];
    for (final m in weekModels) {
      if (m.id == id) return m;
    }
    return null;
  }

  factory Plan.fromJson(Json j) => Plan(
    id: '${j['id']}',
    clubId: '${j['clubId']}',
    name: '${j['nombre'] ?? ''}',
    type: j['tipo'] == null ? PlanType.regular : PlanType.deCable(j['tipo']),
    past: j['pasado'] == true,
    visibility: j['visibilidad'] == null
        ? PlanVisibility.private
        : PlanVisibility.deCable(j['visibilidad']),
    weekModels: [
      for (final m in listaJson(j['modelosSemana'])) WeekModel.fromJson(m),
    ],
    weekAssignment: [
      for (final e in (j['asignacion'] as List? ?? const [])) '$e',
    ],
    published: j['publicado'] == null
        ? null
        : PublishedPlan.fromJson((j['publicado'] as Map).cast<String, dynamic>()),
    auditoria: _auditoria(j['auditoria']),
  );

  Json toJson() => {
    'id': id,
    'clubId': clubId,
    'nombre': name,
    'tipo': type.cable,
    if (past) 'pasado': true,
    'visibilidad': visibility.cable,
    'modelosSemana': [for (final m in weekModels) m.toJson()],
    'asignacion': weekAssignment,
    if (published != null) 'publicado': published!.toJson(),
    'auditoria': auditoria.toJson(),
  };
}
