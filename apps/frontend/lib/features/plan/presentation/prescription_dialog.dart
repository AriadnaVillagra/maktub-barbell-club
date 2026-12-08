import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maktub_core/maktub_core.dart';
import 'package:maktub_ui/maktub_ui.dart';

import '../../catalogo/presentation/catalog_admin_providers.dart';
import '../domain/athlete_loads.dart';
import '../domain/prescription_edit.dart';
import '../domain/prescription_metrics.dart';
import 'cardio_set_fields.dart';
import 'plan_labels.dart';
import 'stretch_muscles_field.dart';

/// Edits a prescription: its sets one by one, with a field per metric of the exercise (reps; `%` if it is loaded by %
/// of RM; kg if it has a fixed load; time, distance, pace, zone and calories for cardio), the muscles to stretch of a
/// stretching exercise, the note, its own timer and the bar override. Returns the edited prescription,
/// or null if cancelled. Nothing is validated here (E5.9 does it when saving). [inheritedTimerLabel] names
/// what an empty timer means: the block's timer in a plan, the WoD's in the library. "Sin temporizador"
/// ([noTimerId]) turns it off for this exercise only.
///
/// A set of an exercise loaded by % of RM is typed in % or in kg (E5.16): typing one clears the other, and each of
/// [athletes] with an RM gets the other value worked out and frozen in the set, shown under it.
///
/// [offerLoad]: an exercise that is not weighted, nor cardio or stretching, still offers the % and kg of one loaded by % (planning, Ari
/// 2026-11-21). Left blank it stays without weight; saving the plan with a weight makes the exercise weighted.
///
/// Kilos per athlete (Ari, 2026-11-21): when [athletes] are a plan's assignment of more than one athlete, a set of an
/// exercise in kilos asks for each athlete's kilos and has no general weight; the reps are the same for all. A set that
/// had one weight opens with it for each athlete. With one athlete, or before the plan is assigned, it keeps one
/// weight. Kilos without % given to an exercise without weight go to each athlete too.
///
/// Kilos per athlete in a set by % (Ari, 2026-11-21): in that same plan for several athletes, a set of an exercise
/// loaded by % of RM has no general kg (the % sets the load) and shows under it, per athlete, a field for the kilos
/// the coach types by hand with what their RM suggests right below ("RM 80 kg × 65 % = 52 kg"). Left blank, the
/// athlete keeps the suggestion.
Future<Prescription?> askPrescription(
  BuildContext context, {
  required Prescription initial,
  required Exercise? exercise,
  String inheritedTimerLabel = 'El del bloque',
  PrescriptionAthletes athletes = const PrescriptionAthletes(),
  bool offerLoad = false,
}) => showDialog<Prescription>(
  context: context,
  builder: (_) => _PrescriptionDialog(
    initial: initial,
    exercise: exercise,
    inheritedTimerLabel: inheritedTimerLabel,
    athletes: athletes,
    offerLoad: offerLoad,
  ),
);

/// Who a prescription's % and kg are worked out for (E5.16), with their RM and factor for its exercise, and the
/// equipment that rounds the kilos (the standard one when null). The plan's assignment, or the athletes chosen in
/// the editor's Detalles card when it has none.
class PrescriptionAthletes {
  const PrescriptionAthletes({this.athletes = const [], this.equipo, this.assigned = false});

  final List<AthleteBasis> athletes;
  final Equipo? equipo;

  /// Whether [athletes] are the plan's assignment (not a choice in Detalles): only then a set in kilos asks for each
  /// one's kilos.
  final bool assigned;

  /// The athletes a set in kilos asks kilos for, one by one, and a set by % offers kilos by hand to; empty when it
  /// keeps one weight.
  List<AthleteBasis> get kgAthletes {
    final ids = [for (final a in athletes) a.id];
    return assigned && asksKgPerAthlete(ids) ? athletes : const [];
  }
}

final _decimalText = RegExp(r'^\d*[.,]?\d*$');

/// Keeps only digits.
final _wholeFormatter = FilteringTextInputFormatter.digitsOnly;

/// Keeps digits and one decimal separator (comma or point).
final _decimalFormatter = TextInputFormatter.withFunction(
  (old, value) => _decimalText.hasMatch(value.text) ? value : old,
);

class _PrescriptionDialog extends ConsumerStatefulWidget {
  const _PrescriptionDialog({
    required this.initial,
    required this.exercise,
    required this.inheritedTimerLabel,
    required this.athletes,
    required this.offerLoad,
  });

  final Prescription initial;
  final Exercise? exercise;
  final String inheritedTimerLabel;
  final PrescriptionAthletes athletes;
  final bool offerLoad;

  @override
  ConsumerState<_PrescriptionDialog> createState() =>
      _PrescriptionDialogState();
}

class _PrescriptionDialogState extends ConsumerState<_PrescriptionDialog> {
  late List<PlanSet> _sets = () {
    final sets = widget.initial.sets.isEmpty ? const [PlanSet()] : widget.initial.sets;
    return _kgPerAthlete ? withKgPerAthlete(sets, [for (final a in _kgAthletes) a.id]) : sets;
  }();
  late String _note = widget.initial.note ?? '';
  late String? _timerId = widget.initial.timerId;

  /// The muscles to stretch; a new stretching prescription starts with the exercise's own.
  late List<String> _muscleGroupIds = widget.initial.muscleGroupIds.isNotEmpty
      ? widget.initial.muscleGroupIds
      : [for (final m in widget.exercise?.muscles ?? const <MuscleShare>[]) m.groupId];
  late String _bar = widget.initial.barKg == null
      ? ''
      : formatNumber(widget.initial.barKg!);

  /// Changes whenever rows are added or removed, so the fields are rebuilt with the new initial texts.
  int _generation = 0;

  /// Per set, how many times typing the other field cleared its % or its kg field (rebuilt empty, not focused).
  final _pctCleared = <int, int>{};
  final _kgCleared = <int, int>{};

  /// Per set, how many times a new % or bar refilled the athletes' kilos (their fields are rebuilt with the new text).
  final _refilled = <int, int>{};

  String _clearedSuffix(Map<int, int> cleared, int i) => (cleared[i] ?? 0) == 0 ? '' : '-${cleared[i]}';

  /// The bar the kilos are rounded on: the one typed here, else the exercise's.
  double? get _barKg => parseTypedNumber(_bar) ?? widget.exercise?.barKg;

  List<AthleteBasis> get _athletes => widget.athletes.athletes;

  List<AthleteBasis> get _kgAthletes => widget.athletes.kgAthletes;

  /// Whether this exercise is in kilos (not by %) and its sets ask for each athlete's kilos.
  bool get _kgPerAthlete =>
      _kgAthletes.isNotEmpty && widget.exercise != null && isKgExercise(widget.exercise!);

  /// Whether this exercise is by % of RM and its sets offer each athlete's kilos by hand, under the suggestion.
  bool get _pctPerAthlete =>
      _kgAthletes.isNotEmpty && (widget.exercise?.metrics.contains(Metric.loadPctRm) ?? false);

  /// The plan's only athlete, when it is assigned to one: the single weight shown is the one proposed to them.
  String? get _onlyAssignedId =>
      widget.athletes.assigned && _athletes.length == 1 ? _athletes.single.id : null;

  Map<String, AthleteSetLoad> _loadsFor(double? pct, double? kg) => athleteLoads(
    pct: pct,
    kg: kg,
    athletes: _athletes,
    equipo: widget.athletes.equipo ?? Equipo.estandarDe(''),
    barKg: _barKg,
  );


  /// The one athlete the loads are for, when there is exactly one and they have an RM: their % and kg then go in the
  /// set's own fields instead of a line under it.
  AthleteBasis? get _single {
    final athletes = _athletes;
    return athletes.length == 1 && (athletes.single.rm ?? 0) > 0 ? athletes.single : null;
  }

  /// [s] worked out again from its % ([fromPct]) or from its kg (E5.16): each athlete's loads, and with a single
  /// athlete the other field too. With several, only what was typed is kept; the kilos typed by hand are overwritten.
  PlanSet _workedOut(PlanSet s, {required bool fromPct}) {
    final pct = fromPct ? s.pct : null;
    final kg = fromPct ? null : s.kg;
    final loads = _loadsFor(pct, kg);
    final own = _single == null ? null : loads[_single!.id];
    return setWith(
      s,
      reps: s.reps,
      pct: fromPct ? pct : own?.pct,
      kg: fromPct ? own?.kg : kg,
      byAthlete: loads,
    );
  }

  /// Rebuilds the fields of set [i] whose value [after] changed from [before], without touching the one being typed.
  void _refreshFields(int i, PlanSet before, PlanSet after, {bool? typedPct}) {
    if (typedPct != true && before.pct != after.pct) _pctCleared[i] = (_pctCleared[i] ?? 0) + 1;
    if (typedPct != false && before.kg != after.kg) _kgCleared[i] = (_kgCleared[i] ?? 0) + 1;
  }

  /// Typed in % or in kg on a % exercise (E5.16).
  void _typeLoad(int i, {required bool inPct, required double? value}) {
    final before = _sets[i];
    final typed = setWith(
      before,
      reps: before.reps,
      pct: inPct ? value : before.pct,
      kg: inPct ? before.kg : value,
    );
    final after = _workedOut(typed, fromPct: inPct);
    setState(() {
      _refreshFields(i, before, after, typedPct: inPct);
      if (inPct) _refilled[i] = (_refilled[i] ?? 0) + 1;
      _sets = [for (final (j, x) in _sets.indexed) j == i ? after : x];
    });
  }

  /// A new bar rounds the kilos differently: the sets typed in % for several athletes are worked out again, and the
  /// kilos typed by hand are overwritten. With a single athlete both fields are filled and it is not known which was
  /// typed, so they stay.
  void _rebar() {
    _sets = [
      for (final (i, s) in _sets.indexed)
        (s.byAthlete.isEmpty && !_pctPerAthlete) || s.pct == null || s.kg != null
            ? s
            : () {
                _refilled[i] = (_refilled[i] ?? 0) + 1;
                return _workedOut(s, fromPct: true);
              }(),
    ];
  }


  bool get _hasPct => switch (widget.exercise) {
    null => _sets.any((s) => s.pct != null),
    final e => e.metrics.contains(Metric.loadPctRm) || (widget.offerLoad && offersLoadTo(e)),
  };

  bool get _isStretching => widget.exercise != null && isStretching(widget.exercise!);

  bool get _asksReps => asksReps(widget.exercise);

  List<Metric> get _cardioMetrics => switch (widget.exercise) {
    null => const [],
    final e => cardioMetricsOf(e),
  };

  Widget _cardioFields(int i, PlanSet set) => CardioSetFields(
    set: set,
    metrics: _cardioMetrics,
    fieldKey: '$i-$_generation',
    onChanged: (metric, value) => _setSet(i, (s) => setWithCardioTarget(s, metric, value)),
  );
  bool get _hasKg =>
      widget.exercise?.metrics.contains(Metric.fixedLoad) ??
      _sets.any((s) => s.kg != null);

  void _changeSet(
    int i, {
    int? Function(PlanSet)? reps,
    double? Function(PlanSet)? pct,
    double? Function(PlanSet)? kg,
  }) {
    final s = _sets[i];
    _sets = [
      for (final (j, x) in _sets.indexed)
        j == i
            ? setWith(
                s,
                reps: reps == null ? s.reps : reps(s),
                pct: pct == null ? s.pct : pct(s),
                kg: kg == null ? s.kg : kg(s),
              )
            : x,
    ];
  }

  /// Kilos typed for an exercise without weight go to each athlete when the plan asks for kilos per athlete.
  List<PlanSet> get _submittedSets {
    final exercise = widget.exercise;
    final unweighted = widget.offerLoad && exercise != null && offersLoadTo(exercise);
    if (_pctPerAthlete) {
      // The kilos each input shows are frozen too, even when never touched: the manual ones stay as typed.
      return [
        for (final s in _sets)
          setWith(
            s,
            reps: s.reps,
            pct: s.pct,
            kg: s.kg,
            byAthlete: {..._loadsFor(s.pct, s.kg), ...s.byAthlete},
          ),
      ];
    }
    return unweighted && _kgAthletes.isNotEmpty ? kgToEachAthlete(_sets, [for (final a in _kgAthletes) a.id]) : _sets;
  }

  /// Replaces set [i] with [change] of it, without rebuilding its fields.
  void _setSet(int i, PlanSet Function(PlanSet) change) {
    _sets = [for (final (j, x) in _sets.indexed) j == i ? change(x) : x];
  }

  /// Under set [i], one column per athlete of the plan: their kilos input and, right below it, what their RM suggests
  /// (only in a set by %). In a set by %, the input opens with the kilos worked out from the set's %, or the ones typed
  /// by hand; a new % fills it in again. Two columns of equal width when the dialog is wide (the same split as Reps and
  /// %), stacked on a phone.
  Widget _athleteKgFields(int i, PlanSet set) {
    final byPct = _pctPerAthlete;
    final suggestions = byPct ? _loadsFor(set.pct, set.kg) : const <String, AthleteSetLoad>{};
    Widget column(AthleteBasis a) {
      final entry = set.byAthlete[a.id];
      final suggested = suggestions[a.id];
      final initial = byPct
          ? switch ((entry != null && entry.manualKg ? entry.kg : null) ?? suggested?.kg) {
              null => '',
              final kg => formatNumber(kg),
            }
          : switch (entry?.kg) {
              null => '',
              final kg => formatNumber(kg),
            };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _numberInput(
            key: byPct
                ? ValueKey('set-manual-kg-$i-${a.id}-$_generation${_clearedSuffix(_refilled, i)}')
                : ValueKey('set-kg-$i-${a.id}-$_generation'),
            label: '${a.name} (kg)',
            initial: initial,
            formatters: [_decimalFormatter],
            onChanged: (t) => _setSet(
              i,
              (s) => byPct
                  ? _withManualKg(s, a, parseTypedNumber(t))
                  : setWithAthleteKg(s, a.id, parseTypedNumber(t)),
            ),
          ),
          if (byPct)
            Padding(
              padding: const EdgeInsets.only(top: Espacio.xs),
              child: Text(
                athleteSuggestion(a, setPct: set.pct, suggested: suggested, number: formatNumber),
                key: Key('set-suggestion-$i-${a.id}'),
                style: context.textos.bodySmall?.copyWith(color: context.esquema.onSurfaceVariant),
              ),
            ),
        ],
      );
    }

    return LayoutBuilder(
      key: Key(byPct ? 'set-athlete-manual-$i' : 'set-athlete-kg-$i'),
      builder: (context, box) {
        final columns = box.maxWidth >= 360 ? 2 : 1;
        final width = (box.maxWidth - Espacio.s * (columns - 1)) / columns;
        return Wrap(
          spacing: Espacio.s,
          runSpacing: Espacio.s,
          children: [
            for (final a in _kgAthletes) SizedBox(width: width, child: column(a)),
          ],
        );
      },
    );
  }

  /// [s] with [a]'s kilos typed by hand as [kg]; blank (or not positive) gives them back the suggestion.
  /// A value equal to the one worked out stays the normal frozen one, not a manual one.
  PlanSet _withManualKg(PlanSet s, AthleteBasis a, double? kg) {
    final computed = _loadsFor(s.pct, s.kg)[a.id];
    final same = kg != null && computed?.kg != null && (computed!.kg! - kg).abs() < 0.0001;
    return setWithAthleteLoad(s, a.id, kg != null && kg > 0 && !same ? manualAthleteLoad(kg, a) : computed);
  }

  void _submit() => Navigator.pop(
    context,
    prescriptionWith(
      widget.initial,
      sets: _submittedSets,
      note: _note,
      timerId: _timerId,
      barKg: parseTypedNumber(_bar),
      muscleGroupIds: _isStretching ? _muscleGroupIds : const [],
    ),
  );

  Widget _numberField({
    required Key key,
    required String label,
    required String initial,
    required List<TextInputFormatter> formatters,
    required ValueChanged<String> onChanged,
  }) => Expanded(
    child: _numberInput(
      key: key,
      label: label,
      initial: initial,
      formatters: formatters,
      onChanged: onChanged,
    ),
  );

  Widget _numberInput({
    required Key key,
    required String label,
    required String initial,
    required List<TextInputFormatter> formatters,
    required ValueChanged<String> onChanged,
  }) => TextFormField(
    key: key,
    initialValue: initial,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: formatters,
    decoration: InputDecoration(labelText: label),
    onChanged: onChanged,
  );

  /// [child] under set [i] in the same frame as its fields: the number column on the left and the delete button's
  /// width (kept, invisible) on the right.
  Widget _underSetRow(int i, Widget child) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(width: Espacio.xl),
      Expanded(child: child),
      Visibility(
        visible: false,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: removeButton(i, keyed: false),
      ),
    ],
  );

  Widget removeButton(int i, {bool keyed = true}) => IconButton(
    key: keyed ? Key('set-remove-$i') : null,
    icon: const Icon(Icons.delete_outline),
    tooltip: 'Quitar serie',
    onPressed: _sets.length <= 1
        ? null
        : () => setState(() {
            _sets = removeSet(_sets, i);
            _generation++;
            _pctCleared.clear();
            _kgCleared.clear();
            _refilled.clear();
          }),
  );

  @override
  Widget build(BuildContext context) {
    final timers = ref.watch(clubTimersProvider).value ?? const [];
    final timerItems = [
      for (final t in timers)
        if (t.estado == CatalogStatus.active || t.id == _timerId) t,
    ];
    final exerciseBar = widget.exercise?.barKg;
    return AlertDialog(
      title: Text(widget.exercise?.name ?? 'Ejercicio'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, set) in _sets.indexed) ...[
                Row(
                  key: Key('set-row-$i'),
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: Espacio.xl,
                      child: Text('${i + 1}', style: context.textos.labelLarge),
                    ),
                    if (_asksReps)
                      _numberField(
                        key: ValueKey('set-reps-$i-$_generation'),
                        label: 'Reps',
                        initial: set.reps?.toString() ?? '',
                        formatters: [_wholeFormatter],
                        onChanged: (t) =>
                            _changeSet(i, reps: (_) => parseTypedReps(t)),
                      )
                    else
                      Expanded(child: _cardioFields(i, set)),
                    if (_hasPct) ...[
                      const SizedBox(width: Espacio.s),
                      _numberField(
                        key: ValueKey('set-pct-$i-$_generation${_clearedSuffix(_pctCleared, i)}'),
                        label: '%',
                        initial: set.pct == null ? '' : formatNumber(set.pct!),
                        formatters: [_decimalFormatter],
                        onChanged: (t) => _typeLoad(i, inPct: true, value: parseTypedNumber(t)),
                      ),
                      if (!_pctPerAthlete) ...[
                        const SizedBox(width: Espacio.s),
                        _numberField(
                          key: ValueKey('set-kg-$i-$_generation${_clearedSuffix(_kgCleared, i)}'),
                          label: 'kg',
                          initial: set.kg == null ? '' : formatNumber(set.kg!),
                          formatters: [_decimalFormatter],
                          onChanged: (t) => _typeLoad(i, inPct: false, value: parseTypedNumber(t)),
                        ),
                      ],
                    ] else if (_hasKg && !_kgPerAthlete) ...[
                      const SizedBox(width: Espacio.s),
                      _numberField(
                        key: ValueKey('set-kg-$i-$_generation'),
                        label: 'kg',
                        initial: switch (singleKgOf(set, _onlyAssignedId)) {
                          null => '',
                          final kg => formatNumber(kg),
                        },
                        formatters: [_decimalFormatter],
                        onChanged: (t) => _setSet(i, (s) => setWithSingleKg(s, parseTypedNumber(t))),
                      ),
                    ],
                    removeButton(i),
                  ],
                ),
                if (_asksReps && _cardioMetrics.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: Espacio.s),
                    child: _underSetRow(i, _cardioFields(i, set)),
                  ),
                if ((_hasKg && _kgPerAthlete) || _pctPerAthlete)
                  Padding(
                    padding: const EdgeInsets.only(top: Espacio.s),
                    child: _underSetRow(i, _athleteKgFields(i, set)),
                  ),
                if (_single == null && !_kgPerAthlete && !_pctPerAthlete
                    ? athleteLoadsSummary(set.byAthlete, _athletes, formatNumber)
                    : '' case final line
                    when line.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: Espacio.xl),
                    child: Text(
                      line,
                      key: Key('set-athletes-$i'),
                      style: context.textos.bodySmall?.copyWith(color: context.esquema.onSurfaceVariant),
                    ),
                  ),
                const SizedBox(height: Espacio.l),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('set-add'),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar serie'),
                  onPressed: () => setState(() {
                    _sets = addSet(_sets);
                    _generation++;
                  }),
                ),
              ),
              const SizedBox(height: Espacio.s),
              if (_isStretching) ...[
                StretchMusclesField(
                  selectedIds: _muscleGroupIds.toSet(),
                  onChanged: (ids) => setState(() => _muscleGroupIds = ids),
                ),
                const SizedBox(height: Espacio.l),
              ],
              TextFormField(
                key: const Key('prescription-note-field'),
                initialValue: _note,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Nota'),
                onChanged: (t) => _note = t,
              ),
              const SizedBox(height: Espacio.l),
              DropdownButtonFormField<String?>(
                key: const Key('prescription-timer-field'),
                initialValue:
                    _timerId == noTimerId ||
                        timerItems.any((t) => t.id == _timerId)
                    ? _timerId
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Temporizador'),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(widget.inheritedTimerLabel),
                  ),
                  const DropdownMenuItem<String?>(
                    value: noTimerId,
                    child: Text('Sin temporizador'),
                  ),
                  for (final t in timerItems)
                    DropdownMenuItem<String?>(
                      value: t.id,
                      child: Text(t.nombre),
                    ),
                ],
                onChanged: (id) => setState(() => _timerId = id),
              ),
              const SizedBox(height: Espacio.l),
              TextFormField(
                key: const Key('prescription-bar-field'),
                initialValue: _bar,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [_decimalFormatter],
                decoration: InputDecoration(
                  labelText: 'Barra (kg)',
                  helperText: switch (exerciseBar) {
                    null => 'Vacío: la del ejercicio',
                    noBarKg => 'Vacío: el ejercicio va sin barra',
                    final kg =>
                      'Vacío: la del ejercicio (${formatNumber(kg)} kg)',
                  },
                ),
                onChanged: (t) => setState(() {
                  _bar = t;
                  _rebar();
                }),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('prescription-ok'),
          onPressed: _submit,
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}
