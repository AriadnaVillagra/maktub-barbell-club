import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maktub_core/maktub_core.dart';
import 'package:maktub_ui/maktub_ui.dart';

import '../../access/presentation/providers.dart'
    show meProvider, planAccessProvider;
import '../../catalogo/presentation/catalog_admin_widgets.dart'
    show asyncView, confirmAction, showApiError, showNotice;
import '../../catalogo/presentation/exercise_picker.dart';
import '../../catalogo/presentation/catalog_admin_providers.dart';
import '../../catalogo/presentation/exercise_catalog_providers.dart';
import '../domain/athlete_loads.dart';
import '../domain/models_view.dart';
import '../domain/plan_draft.dart';
import '../domain/prescription_defaults.dart';
import 'block_dialog.dart';
import 'plan_dialogs.dart';
import 'plan_athletes_providers.dart';
import 'plan_labels.dart';
import 'prescription_dialog.dart';
import 'wod_picker.dart';
import 'providers.dart';
import 'reveal_on_add.dart';

/// Editor of a plan's structure: week models, the assignment of the 4 weeks and the days of each model.
/// Edits stay in memory until the save action in the app bar validates and sends them (E5.9); a failed
/// save leaves them as they are. Leaving with changes asks before discarding them.
class PlanEditorPage extends ConsumerWidget {
  const PlanEditorPage({
    super.key,
    required this.planId,
    required this.listPath,
  });

  final String planId;

  /// The plan list, where leaving the editor goes.
  final String listPath;

  /// Copies the saved plan into a new one (to repeat it, e.g. a history plan) and opens its editor.
  Future<void> _copyAsNew(
    BuildContext context,
    WidgetRef ref,
    Plan plan,
  ) async {
    final name = await askPlanName(
      context,
      title: 'Copiar como plan nuevo',
      initial: '${plan.name} (copia)',
    );
    if (name == null || !context.mounted) return;
    try {
      final copy = await copyPlanAsNew(ref, plan, name);
      if (copy != null && context.mounted) {
        context.go('$listPath/${Uri.encodeComponent(copy.id)}');
      }
    } catch (e) {
      if (context.mounted) showApiError(context, e);
    }
  }

  /// Deletes the plan after confirming and goes back to the list (E8.9). What was recorded with it stays.
  Future<void> _delete(BuildContext context, WidgetRef ref, Plan plan) async {
    final ok = await confirmAction(
      context,
      title: 'Eliminar plan',
      body:
          'Se elimina "${plan.name}" con sus asignaciones y deja de verse en el calendario. '
          'Las series que ya se registraron con este plan se conservan para los informes. '
          'No se puede deshacer.',
      action: 'Eliminar',
    );
    if (!ok || !context.mounted) return;
    try {
      await deletePlan(ref, plan);
      if (context.mounted) context.go(listPath);
    } catch (e) {
      if (context.mounted) showApiError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = planEditorProvider(planId);
    final value = ref.watch(editor);
    final dirty = value.value?.isDirty ?? false;
    final saving = ref.watch(planSaveProvider(planId)).saving;
    // Exercises the save made weighted in the catalog: said in passing, nothing to do about it.
    ref.listen(planSaveProvider(planId), (before, after) {
      if (after.justSaved && before?.justSaved != true) {
        for (final notice in gainedLoadNotices(
          after.gainedLoad,
          after.loadFailed,
        )) {
          showNotice(context, notice);
        }
      }
    });
    final access = value.hasValue
        ? ref.watch(planAccessProvider)(value.requireValue.base)
        : null;
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirmDiscard(context) && context.mounted) {
          context.go(listPath);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(value.value?.base.name ?? 'Plan'),
          bottom: dirty
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(Espacio.xl),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Espacio.xs),
                    child: Text(
                      'Cambios sin guardar',
                      key: const Key('plan-dirty'),
                      style: context.textos.labelMedium,
                    ),
                  ),
                )
              : null,
          actions: [
            if (value.hasValue)
              IconButton(
                key: const Key('plan-copy'),
                icon: const Icon(Icons.copy_all_outlined),
                tooltip: dirty
                    ? 'Guardá los cambios para copiar el plan'
                    : 'Copiar como plan nuevo',
                onPressed: dirty || saving
                    ? null
                    : () => _copyAsNew(context, ref, value.requireValue.base),
              ),
            // Only its creator and the club admins delete it.
            if (access?.manage ?? false)
              IconButton(
                key: const Key('plan-delete'),
                icon: Icon(
                  Icons.delete_outline,
                  color: saving ? null : context.esquema.error,
                ),
                tooltip: 'Eliminar plan',
                onPressed: saving
                    ? null
                    : () => _delete(context, ref, value.requireValue.base),
              ),
            if (access?.edit ?? false)
              Padding(
                padding: const EdgeInsets.only(right: Espacio.s),
                child: FilledButton.icon(
                  key: const Key('plan-save'),
                  icon: saving
                      ? const SizedBox.square(
                          dimension: Espacio.l,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text('Guardar'),
                  onPressed: dirty && !saving
                      ? () => ref.read(planSaveProvider(planId).notifier).save()
                      : null,
                ),
              ),
          ],
        ),
        body: asyncView(
          value,
          onRetry: () => ref.invalidate(editor),
          builder: (draft) => _Editor(planId: planId, draft: draft),
        ),
      ),
    );
  }
}

class _Editor extends ConsumerWidget {
  const _Editor({required this.planId, required this.draft});

  final String planId;
  final PlanDraft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.read(planEditorProvider(planId).notifier);
    final save = ref.watch(planSaveProvider(planId));
    final publish = ref.watch(planPublishProvider(planId));
    final modelsView = ref.watch(modelsViewProvider);
    final phone = MediaQuery.sizeOf(context).width < 600;
    // A plan shared read-only by another coach: shown as it is, with nothing to change.
    final readOnly = !ref.watch(planAccessProvider)(draft.base).edit;
    return _ReadOnlyScope(
      readOnly: readOnly,
      child: ListView(
        padding: const EdgeInsets.all(Espacio.l),
        children: [
          if (readOnly) ...[
            Text(
              'Este plan es de otro coach y está compartido solo para ver. Podés asignarlo, o copiarlo como plan ',
              key: const Key('plan-read-only'),
              style: context.textos.bodyMedium?.copyWith(
                color: context.esquema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Espacio.l),
          ],
          _PublishStatus(planId: planId, draft: draft),
          const SizedBox(height: Espacio.l),
          if (publish.problems.isNotEmpty || publish.error != null) ...[
            ListaDeProblemas(
              key: const Key('plan-publish-problems'),
              titulo: publish.title ?? 'No se publicó el plan.',
              problemas: publish.problems.isNotEmpty
                  ? [
                      for (final p in publish.problems)
                        ProblemaMaktub(p.message, ubicacion: p.location),
                    ]
                  : [ProblemaMaktub(publish.error!)],
            ),
            const SizedBox(height: Espacio.l),
          ],

          if (save.problems.isNotEmpty || save.error != null) ...[
            ListaDeProblemas(
              key: const Key('plan-problems'),
              titulo: save.title ?? 'No se guardó el plan.',
              problemas: save.problems.isNotEmpty
                  ? [
                      for (final p in save.problems)
                        ProblemaMaktub(p.message, ubicacion: p.location),
                    ]
                  : [ProblemaMaktub(save.error!)],
            ),
            const SizedBox(height: Espacio.l),
          ],
          if (save.justSaved && !draft.isDirty) ...[
            Text(
              'Plan guardado · id ${draft.base.id}',
              key: const Key('plan-saved'),
              style: context.textos.labelLarge,
            ),
            const SizedBox(height: Espacio.l),
          ],
          const SizedBox(height: Espacio.xl),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Modelos de semana',
                  style: context.textos.titleMedium,
                ),
              ),
              // Like a folder's views (Ari): every day in full, or one row per day with its blocks as tags.
              SegmentedButton<ModelsView>(
                key: const Key('models-view'),
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                // On a phone the labels only fit without icons, like the calendar views.
                segments: [
                  ButtonSegment(
                    value: ModelsView.detailed,
                    icon: phone ? null : const Icon(Icons.view_agenda_outlined),
                    label: const Text('Detallada'),
                  ),
                  ButtonSegment(
                    value: ModelsView.compact,
                    icon: phone ? null : const Icon(Icons.view_headline),
                    label: const Text('Compacta'),
                  ),
                ],
                selected: {modelsView},
                onSelectionChanged: (v) =>
                    ref.read(modelsViewProvider.notifier).choose(v.first),
              ),
            ],
          ),
          const SizedBox(height: Espacio.s),
          if (draft.weekModels.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Espacio.m),
              child: Text(
                'Todavía no hay modelos de semana.',
                key: Key('models-empty'),
              ),
            ),
          for (final model in draft.weekModels)
            RevealOnAdd(
              target: 'model-${model.id}',
              child: _ModelCard(
                key: Key('model-${model.id}'),
                model: model,
                draft: draft,
                editor: editor,
                compact: modelsView == ModelsView.compact,
              ),
            ),
          const SizedBox(height: Espacio.s),
          if (!readOnly)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('model-add'),
                icon: const Icon(Icons.add),
                label: const Text('Agregar modelo'),
                onPressed: () async {
                  final name = await askPlanName(
                    context,
                    title: 'Nuevo modelo de semana',
                    initial: draft.suggestedModelName,
                  );
                  if (name != null) editor.addModel(name);
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// What the athletes see of the plan (draft, published, or published with unpublished changes) and the
/// "Publicar" button, which is always there and only enabled when the saved plan is complete and has
/// something to publish.
class _PublishStatus extends ConsumerStatefulWidget {
  const _PublishStatus({required this.planId, required this.draft});

  final String planId;
  final PlanDraft draft;

  @override
  ConsumerState<_PublishStatus> createState() => _PublishStatusState();
}

class _PublishStatusState extends ConsumerState<_PublishStatus> {
  // Open while a week has no model, so a new plan shows what is missing.
  late bool _expanded = widget.draft.assignment.contains(null);

  String get planId => widget.planId;
  PlanDraft get draft => widget.draft;

  @override
  Widget build(BuildContext context) {
    final plan = draft.base;
    final publishing = ref.watch(planPublishProvider(planId)).publishing;
    final publishable = ref.watch(planPublishableProvider(planId));
    final block = ref.watch(planPublishBlockProvider(planId));
    // Right after saving an unfinished plan, the save notice already lists what is missing.
    final listedBySave = ref
        .watch(planSaveProvider(planId))
        .problems
        .isNotEmpty;
    final (label, detail) = switch (plan.published) {
      null => ('Borrador', 'Los atletas todavía no ven este plan.'),
      _ when plan.hasUnpublishedChanges => (
        'Publicado con cambios sin publicar',
        'Los atletas ven la última versión publicada.',
      ),
      _ => ('Publicado', 'Los atletas ven la versión guardada.'),
    };
    final editor = ref.read(planEditorProvider(planId).notifier);
    final access = ref.watch(planAccessProvider)(plan);
    // Who the % and kg are worked out for (E5.16): the assignment's athletes, or those chosen here without one.
    final forWhom = plan.type == PlanType.history
        ? null
        : ref.watch(planAthletesProvider(planId)).value;
    final chosen = ref.watch(planAthleteChoiceProvider(planId));
    final calculated = [
      for (final a in forWhom?.athletes ?? const <PlanAthlete>[])
        if (forWhom!.assigned || (chosen?.contains(a.id) ?? true)) a,
    ];
    // The details at a glance while closed: type, Activo / Pasado and the model of each week.
    final summary = Wrap(
      key: const Key('plan-details-summary'),
      spacing: Espacio.xs,
      runSpacing: Espacio.xs,
      children: [
        switch ((plan.published, plan.hasUnpublishedChanges)) {
          (null, _) => InsigniaMaktub(
            'Borrador',
            context.colores.insigniaPropio,
          ),
          (_, true) => InsigniaMaktub(
            'Publicado con cambios',
            context.colores.alertaContenedor,
          ),
          _ => InsigniaMaktub('Publicado', context.colores.exitoContenedor),
        },
        InsigniaMaktub(planTypeLabel(plan.type), context.colores.insigniaBase),
        if (plan.type != PlanType.history)
          draft.past
              ? InsigniaMaktub('Pasado', context.colores.insigniaBase)
              : InsigniaMaktub('Activo', context.colores.exitoContenedor),
        if (calculated.isNotEmpty)
          InsigniaMaktub(
            'Para ${calculated.map((a) => a.name).join(', ')}',
            context.colores.insigniaBase,
            key: const Key('plan-for-whom-summary'),
          ),
        for (final (w, id) in draft.assignment.indexed)
          switch (draft.modelById(id)) {
            null => InsigniaMaktub(
              'S${w + 1} Sin modelo',
              context.colores.alertaContenedor,
            ),
            final m => InsigniaMaktub(
              'S${w + 1} ${m.name}',
              context.colores.insigniaBase,
            ),
          },
      ],
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status and Publicar, type, Activo / Pasado and the cycle assignment.
          ExpansionTile(
            key: const Key('plan-details'),
            title: const Text('Detalles'),
            subtitle: _expanded
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: Espacio.xs),
                    child: summary,
                  ),
            initiallyExpanded: _expanded,
            onExpansionChanged: (open) => setState(() => _expanded = open),
            shape: const Border(),
            collapsedShape: const Border(),
            childrenPadding: const EdgeInsets.fromLTRB(
              Espacio.m,
              0,
              Espacio.m,
              Espacio.m,
            ),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          key: const Key('plan-status'),
                          style: context.textos.titleSmall,
                        ),
                        Text(detail, style: context.textos.bodyMedium),
                      ],
                    ),
                  ),
                  if (access.edit) ...[
                    const SizedBox(width: Espacio.m),
                    FilledButton.icon(
                      key: const Key('plan-publish'),
                      icon: publishing
                          ? const SizedBox.square(
                              dimension: Espacio.l,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.publish_outlined),
                      label: const Text('Publicar'),
                      onPressed: publishable && !publishing
                          ? () => ref
                                .read(planPublishProvider(planId).notifier)
                                .publish()
                          : null,
                    ),
                  ],
                ],
              ),
              // Why Publicar is off, always in sight: what is missing (a long list folds), or what to do.
              if (access.edit &&
                  block != null &&
                  !publishing &&
                  !(listedBySave && block.problems.isNotEmpty)) ...[
                const SizedBox(height: Espacio.m),
                if (block.problems.isNotEmpty)
                  ListaDeProblemas(
                    key: const Key('plan-publish-blocked'),
                    titulo: block.message,
                    plegarDesde: 4,
                    problemas: [
                      for (final p in block.problems)
                        ProblemaMaktub(p.message, ubicacion: p.location),
                    ],
                  )
                else
                  Text(
                    block.message,
                    key: const Key('plan-publish-hint'),
                    style: context.textos.bodyMedium?.copyWith(
                      color: context.esquema.onSurfaceVariant,
                    ),
                  ),
              ],
              const Divider(height: Espacio.xl),
              Text(
                '${planTypeLabel(plan.type)} · ciclo de $planCycleWeeks semanas',
                style: context.textos.bodyLarge,
              ),
              // Where the plans list shows it. A history plan is always past, so it has no choice.
              if (plan.type != PlanType.history && !access.edit) ...[
                const SizedBox(height: Espacio.xs),
                Text(
                  draft.past ? 'Pasado' : 'Activo',
                  style: context.textos.bodyLarge,
                ),
              ] else if (plan.type != PlanType.history) ...[
                const SizedBox(height: Espacio.m),
                SegmentedButton<bool>(
                  key: const Key('plan-past'),
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Activo')),
                    ButtonSegment(value: true, label: Text('Pasado')),
                  ],
                  selected: {draft.past},
                  onSelectionChanged: (s) => editor.setPast(s.first),
                ),
              ],
              // Who else among the club's coaches reaches it. Only its creator and the club admins choose.
              const SizedBox(height: Espacio.l),
              Text('Quién lo ve', style: context.textos.titleMedium),
              const SizedBox(height: Espacio.xs),
              if (access.manage)
                SegmentedButton<PlanVisibility>(
                  key: const Key('plan-visibility'),
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: PlanVisibility.private,
                      label: Text('Privado'),
                    ),
                    ButtonSegment(
                      value: PlanVisibility.sharedReadOnly,
                      label: Text('Para ver'),
                    ),
                    ButtonSegment(
                      value: PlanVisibility.sharedEditable,
                      label: Text('Para editar'),
                    ),
                  ],
                  selected: {draft.visibility},
                  onSelectionChanged: (s) => editor.setVisibility(s.first),
                )
              else
                Text(
                  planVisibilityLabel(draft.visibility),
                  key: const Key('plan-visibility-label'),
                  style: context.textos.bodyLarge,
                ),
              const SizedBox(height: Espacio.xs),
              Text(
                planVisibilityDetail(draft.visibility),
                style: context.textos.bodyMedium?.copyWith(
                  color: context.esquema.onSurfaceVariant,
                ),
              ),
              if (forWhom != null && forWhom.athletes.isNotEmpty) ...[
                const SizedBox(height: Espacio.l),
                Text('Calcular % y kg para', style: context.textos.titleMedium),
                const SizedBox(height: Espacio.xs),
                if (forWhom.assigned)
                  Text(
                    '${calculated.map((a) => a.name).join(', ')}, por la asignación del plan.',
                    key: const Key('plan-for-whom-assigned'),
                    style: context.textos.bodyMedium,
                  )
                else
                  Wrap(
                    spacing: Espacio.s,
                    runSpacing: Espacio.xs,
                    children: [
                      for (final a in forWhom.athletes)
                        FilterChip(
                          key: Key('plan-for-whom-${a.id}'),
                          label: Text(a.name),
                          selected: chosen?.contains(a.id) ?? true,
                          onSelected: (on) => ref
                              .read(planAthleteChoiceProvider(planId).notifier)
                              .choose({
                                for (final x in forWhom.athletes)
                                  if (x.id == a.id
                                      ? on
                                      : (chosen?.contains(x.id) ?? true))
                                    x.id,
                              }),
                        ),
                    ],
                  ),
              ],
              const SizedBox(height: Espacio.l),
              Text('Asignación', style: context.textos.titleMedium),
              _Assignment(draft: draft, onAssign: editor.assign),
            ],
          ),
        ],
      ),
    );
  }
}

class _Assignment extends StatelessWidget {
  const _Assignment({required this.draft, required this.onAssign});

  final PlanDraft draft;
  final void Function(int week, String? modelId) onAssign;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Espacio.s),
    child: Column(
      children: [
        for (var w = 0; w < planCycleWeeks; w++)
          Row(
            children: [
              Expanded(child: Text('Semana ${w + 1}')),
              if (_ReadOnlyScope.of(context))
                Text(
                  draft.modelById(draft.assignment[w])?.name ?? 'Sin modelo',
                  key: Key('assign-$w'),
                )
              else
                DropdownButton<String?>(
                  key: Key('assign-$w'),
                  value: draft.assignment[w],
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Sin modelo'),
                    ),
                    for (final m in draft.weekModels)
                      DropdownMenuItem<String?>(
                        value: m.id,
                        child: Text(m.name),
                      ),
                  ],
                  onChanged: (id) => onAssign(w, id),
                ),
            ],
          ),
      ],
    ),
  );
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({
    super.key,
    required this.model,
    required this.draft,
    required this.editor,
    this.compact = false,
  });

  final WeekModel model;
  final PlanDraft draft;
  final PlanEditor editor;

  /// The compact view: each day is a row with its blocks as tags until it is opened.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final id = model.id;
    final readOnly = _ReadOnlyScope.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Espacio.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    model.name.isEmpty ? 'Sin nombre' : model.name,
                    style: context.textos.titleSmall,
                  ),
                ),
                if (!readOnly) ...[
                  const SizedBox(width: Espacio.s),
                  Flexible(
                    child: TextButton.icon(
                      key: Key('day-add-$id'),
                      icon: const Icon(Icons.add),
                      label: Text(
                        draft.canAddDay(id)
                            ? 'Agregar día'
                            : 'Máximo $maxDaysPerWeek días',
                        overflow: TextOverflow.ellipsis,
                      ),
                      onPressed: draft.canAddDay(id)
                          ? () => editor.addDay(id)
                          : null,
                    ),
                  ),
                  const Spacer(),
                  // Rename, copy and remove in a menu, so the header fits on a phone.
                  PopupMenuButton<String>(
                    key: Key('model-menu-$id'),
                    tooltip: 'Opciones del modelo',
                    onSelected: (action) async {
                      switch (action) {
                        case 'rename':
                          final name = await askPlanName(
                            context,
                            title: 'Renombrar modelo',
                            initial: model.name,
                          );
                          if (name != null) editor.renameModel(id, name);
                        case 'copy':
                          editor.copyModel(id);
                        case 'remove':
                          editor.removeModel(id);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        key: Key('model-rename-$id'),
                        value: 'rename',
                        child: const ListTile(
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Renombrar'),
                        ),
                      ),
                      PopupMenuItem(
                        key: Key('model-copy-$id'),
                        value: 'copy',
                        child: const ListTile(
                          leading: Icon(Icons.copy_outlined),
                          title: Text('Copiar modelo'),
                        ),
                      ),
                      PopupMenuItem(
                        key: Key('model-remove-$id'),
                        value: 'remove',
                        child: const ListTile(
                          leading: Icon(Icons.delete_outline),
                          title: Text('Quitar modelo'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            for (final (i, _) in model.days.indexed) ...[
              if (i > 0) const Divider(),
              RevealOnAdd(
                target: 'day-$id-$i',
                child: _DayTile(
                  key: Key('day-$id-$i'),
                  modelId: id,
                  index: i,
                  day: model.days[i],
                  draft: draft,
                  editor: editor,
                  compact: compact,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One day of a week model with its blocks (add, edit, remove).
class _DayTile extends ConsumerStatefulWidget {
  const _DayTile({
    super.key,
    required this.modelId,
    required this.index,
    required this.day,
    required this.draft,
    required this.editor,
    this.compact = false,
  });

  final String modelId;
  final int index;
  final PlanDay day;
  final PlanDraft draft;
  final PlanEditor editor;

  /// Shows the day as one row with a tag per block; tapping it opens the day in full.
  final bool compact;

  @override
  ConsumerState<_DayTile> createState() => _DayTileState();
}

class _DayTileState extends ConsumerState<_DayTile> {
  // An empty day (a new one) starts open in the compact view, ready to add blocks.
  late bool _open = widget.day.blocks.isEmpty;

  String get modelId => widget.modelId;
  int get index => widget.index;
  PlanDay get day => widget.day;
  PlanDraft get draft => widget.draft;
  PlanEditor get editor => widget.editor;

  @override
  Widget build(BuildContext context) {
    final collapsed = widget.compact && !_open;
    final readOnly = _ReadOnlyScope.of(context);
    final categories = ref.watch(catalogCategoriesProvider).value ?? const [];
    final timers = ref.watch(clubTimersProvider).value ?? const [];
    String? categoryName(String? id) {
      for (final c in categories) {
        if (c.id == id) return c.name;
      }
      return null;
    }

    String? timerName(String? id) {
      for (final t in timers) {
        if (t.id == id) return t.nombre;
      }
      return null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          key: Key('day-header-$modelId-$index'),
          contentPadding: EdgeInsets.zero,
          leading: widget.compact
              ? Icon(_open ? Icons.expand_less : Icons.expand_more)
              : const Icon(Icons.today_outlined),
          title: Text(day.name ?? 'Día ${index + 1}'),
          onTap: widget.compact ? () => setState(() => _open = !_open) : null,
          subtitle: collapsed
              ? Padding(
                  padding: const EdgeInsets.only(top: Espacio.xs),
                  child: day.blocks.isEmpty
                      ? const Text('Sin bloques')
                      : Wrap(
                          key: Key('day-tags-$modelId-$index'),
                          spacing: Espacio.xs,
                          runSpacing: Espacio.xs,
                          children: [
                            for (final b in day.blocks)
                              InsigniaMaktub(
                                b.prescriptions.isEmpty
                                    ? b.name
                                    : '${b.name} · ${b.prescriptions.length}',
                                context.colores.insigniaBase,
                              ),
                          ],
                        ),
                )
              : null,
          trailing: readOnly
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: Key('day-copy-$modelId-$index'),
                      icon: const Icon(Icons.copy_outlined),
                      tooltip: 'Duplicar día en otro modelo',
                      onPressed: draft.weekModels.length < 2
                          ? null
                          : () async {
                              final target = await showDialog<String>(
                                context: context,
                                builder: (context) => SimpleDialog(
                                  title: const Text('Duplicar día en'),
                                  children: [
                                    for (final m in draft.weekModels)
                                      if (m.id != modelId)
                                        SimpleDialogOption(
                                          key: Key('day-copy-to-${m.id}'),
                                          onPressed: draft.canAddDay(m.id)
                                              ? () =>
                                                    Navigator.pop(context, m.id)
                                              : null,
                                          child: Text(
                                            draft.canAddDay(m.id)
                                                ? 'Modelo ${m.name}'
                                                : 'Modelo ${m.name} (ya tiene 7 días)',
                                          ),
                                        ),
                                  ],
                                ),
                              );
                              if (target != null) {
                                editor.copyDayTo(modelId, index, target);
                              }
                            },
                    ),
                    IconButton(
                      key: Key('day-remove-$modelId-$index'),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Quitar día',
                      onPressed: draft.canRemoveDay(modelId)
                          ? () => editor.removeDay(modelId, index)
                          : null,
                    ),
                  ],
                ),
        ),
        if (!collapsed)
          Padding(
            padding: const EdgeInsets.only(left: Espacio.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Blocks are reordered by dragging their handle (no arrows, decided after the E5 test).
                ReorderableListView(
                  key: Key('blocks-$modelId-$index'),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  onReorderItem: (from, to) =>
                      editor.moveBlock(modelId, index, from, to),
                  children: [
                    for (final (b, block) in day.blocks.indexed)
                      Column(
                        key: ValueKey('block-item-$modelId-$index-$b'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (b > 0) const Divider(),
                          RevealOnAdd(
                            target: 'block-$modelId-$index-$b',
                            child: _BlockTile(
                              key: Key('block-$modelId-$index-$b'),
                              keyPrefix: '$modelId-$index',
                              index: b,
                              block: block,
                              categoryName: categoryName(block.categoryId),
                              timerName: timerName(block.timerId),
                              editor: editor,
                              modelId: modelId,
                              day: index,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (!readOnly)
                  TextButton.icon(
                    key: Key('block-add-$modelId-$index'),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar bloque'),
                    onPressed: () async {
                      final fields = await askBlock(context);
                      if (fields == null) return;
                      editor.addBlock(
                        modelId,
                        index,
                        PlanBlock(
                          name: fields.name,
                          categoryId: fields.categoryId,
                          timerId: fields.timerId,
                          note: fields.note,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One block of a day with its prescriptions (add with the category's exercise picker, remove). E5.8
/// edits their sets.
/// A subtitle that takes no space when there is nothing to say.
Widget? _textOrNull(String text) => text.isEmpty ? null : Text(text);

class _BlockTile extends ConsumerWidget {
  const _BlockTile({
    super.key,
    required this.keyPrefix,
    required this.modelId,
    required this.day,
    required this.index,
    required this.block,
    required this.categoryName,
    required this.timerName,
    required this.editor,
  });

  final String keyPrefix;
  final String modelId;
  final int day;
  final int index;
  final PlanBlock block;
  final String? categoryName;
  final String? timerName;
  final PlanEditor editor;

  /// What "inherit" means for a prescription of this block, as [timerForSet] resolves it: a timed block's timer and
  /// a WoD's are the block's own, never a rest after a set.
  String get _inheritedTimerLabel {
    final inherits =
        block.executionMode != ExecutionMode.timed &&
        block.categoryId != wodCategoryId;
    final name = inherits && block.timerId != null ? timerName : null;
    return name == null ? 'Del bloque (ninguno)' : 'Del bloque ($name)';
  }

  /// Who the plan is for, with their RM and factor for [exercise], and the club's equipment: what the prescription
  /// dialog converts % and kg with (E5.16). Without an assignment, those chosen in the Detalles card. Empty when they
  /// cannot be read.
  /// Whether the dialog offers % and kg on [exercise] even if it is not weighted: only to who can make it weighted in
  /// the catalog when the plan is saved ([exercisesGainingLoad]).
  bool _offersLoad(WidgetRef ref, Exercise? exercise) =>
      exercise != null &&
      (ref.read(meProvider).value?.canWriteCatalog(exercise) ?? false);

  Future<PrescriptionAthletes> _loadBasis(
    WidgetRef ref,
    Exercise? exercise,
  ) async {
    if (exercise == null) return const PrescriptionAthletes();
    try {
      final plan = await ref.read(planAthletesProvider(editor.planId).future);
      final exercises = await ref.read(catalogExercisesProvider.future);
      final rmId = rmExerciseIdFor(exercise, {
        for (final e in exercises) e.id: e,
      });
      final equipo = await ref.read(clubTeamProvider.future);
      final bases = athleteBases(plan.athletes, rmId, hoy());
      if (plan.assigned) {
        return PrescriptionAthletes(
          athletes: bases,
          equipo: equipo,
          assigned: true,
        );
      }
      final chosen = ref.read(planAthleteChoiceProvider(editor.planId));
      return PrescriptionAthletes(
        athletes: [
          for (final a in bases)
            if (chosen?.contains(a.id) ?? true) a,
        ],
        equipo: equipo,
      );
    } catch (_) {
      return const PrescriptionAthletes();
    }
  }

  Future<void> _addExercise(BuildContext context, WidgetRef ref) async {
    final isWod = block.categoryId == wodCategoryId;
    final exercise = await showExercisePicker(
      context,
      categoryId: isWod ? null : block.categoryId,
      showCategoryFilter: isWod,
    );
    if (exercise == null) return;
    final timers = await ref.read(clubTimersProvider.future);
    final basis = await _loadBasis(ref, exercise);
    if (!context.mounted) return;
    // The sets are set right away (Ari: picking the exercise and then tapping it again was not
    // intuitive), starting from the defaults. Cancelling adds nothing.
    final prescription = await askPrescription(
      context,
      initial: defaultPrescription(
        exercise,
        categoryId: block.categoryId,
        activeTimerIds: [
          for (final t in timers)
            if (t.estado == CatalogStatus.active) t.id,
        ],
      ),
      exercise: exercise,
      inheritedTimerLabel: _inheritedTimerLabel,
      athletes: basis,
      offerLoad: _offersLoad(ref, exercise),
    );
    if (prescription == null) return;
    editor.addPrescription(modelId, day, index, prescription);
  }

  /// Copies a WoD of the library into this block (timer, note and exercises with their sets).
  Future<void> _addWod(BuildContext context) async {
    final wod = await showWodPicker(context);
    if (wod == null) return;
    editor.addWod(modelId, day, index, wod);
  }

  void _setModes({ExecutionMode? execution}) => editor.updateBlock(
    modelId,
    day,
    index,
    (b) => PlanBlock(
      name: b.name,
      categoryId: b.categoryId,
      executionMode: execution ?? b.executionMode,
      athleteMode: b.athleteMode,
      timerId: b.timerId,
      note: b.note,
      prescriptions: b.prescriptions,
    ),
  );

  Future<void> _editPrescription(
    BuildContext context,
    WidgetRef ref,
    int p,
    Prescription prescription,
    Exercise? exercise,
  ) async {
    final basis = await _loadBasis(ref, exercise);
    if (!context.mounted) return;
    final edited = await askPrescription(
      context,
      initial: prescription,
      exercise: exercise,
      inheritedTimerLabel: _inheritedTimerLabel,
      athletes: basis,
      offerLoad: _offersLoad(ref, exercise),
    );
    if (edited == null) return;
    editor.updatePrescription(modelId, day, index, p, edited);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = ref.watch(catalogExercisesProvider).value ?? const [];
    final timers = ref.watch(clubTimersProvider).value ?? const [];
    // Loaded ahead (and kept) for the prescription dialog's % and kg (E5.16).
    ref.watch(planAthletesProvider(editor.planId));
    Exercise? exerciseOf(String? id) {
      for (final e in exercises) {
        if (e.id == id) return e;
      }
      return null;
    }

    String exerciseName(String? id) =>
        exerciseOf(id)?.name ?? id ?? 'Sin ejercicio';

    String timerLabel(String id) {
      if (id == noTimerId) return 'ninguno';
      for (final t in timers) {
        if (t.id == id) return t.nombre;
      }
      return id;
    }

    // The category is not repeated under the name (Ari: it usually is the name); only the timer and
    // the note, when there are.
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final readOnly = _ReadOnlyScope.of(context);
    final details = block.timerId == null
        ? null
        : 'Temporizador: ${timerName ?? block.timerId}';
    final tile = ListTile(
      contentPadding: EdgeInsets.zero,
      leading: readOnly
          ? null
          : ManijaArrastre(
              key: Key('block-drag-$keyPrefix-$index'),
              index: index,
              tooltip: 'Mover bloque',
            ),
      horizontalTitleGap: Espacio.m,
      title: Text(block.name),
      subtitle: details == null && block.note == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (details != null) Text(details),
                if (block.note != null)
                  Text(block.note!, key: Key('block-note-$keyPrefix-$index')),
              ],
            ),
      onTap: readOnly
          ? null
          : () async {
              final fields = await askBlock(context, initial: block);
              if (fields == null) return;
              editor.updateBlock(
                modelId,
                day,
                index,
                (b) => PlanBlock(
                  name: fields.name,
                  categoryId: fields.categoryId,
                  executionMode: b.executionMode,
                  athleteMode: b.athleteMode,
                  timerId: fields.timerId,
                  note: fields.note,
                  prescriptions: b.prescriptions,
                ),
              );
            },
      trailing: readOnly
          ? (block.categoryId == wodCategoryId
                ? null
                : Text(
                    _executionLabel(block.executionMode),
                    key: Key('block-execution-label-$keyPrefix-$index'),
                    style: context.textos.labelLarge,
                  ))
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Espacio.s,
              children: [
                // The athlete mode (simultaneous or by turns) is chosen live in the guided mode, not here; the
                // block keeps the one it has.
                if (block.categoryId != wodCategoryId)
                  SegmentedButton<ExecutionMode>(
                    key: Key('block-execution-$keyPrefix-$index'),
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                    // On a phone only the icons fit next to the name; the tooltip says which is which.
                    segments: [
                      ButtonSegment(
                        value: ExecutionMode.sequential,
                        icon: narrow
                            ? const Icon(Icons.format_list_numbered)
                            : null,
                        tooltip: narrow ? 'Secuencial' : null,
                        label: narrow ? null : const Text('Secuencial'),
                      ),
                      ButtonSegment(
                        value: ExecutionMode.circuit,
                        icon: narrow ? const Icon(Icons.repeat) : null,
                        tooltip: narrow ? 'Circuito' : null,
                        label: narrow ? null : const Text('Circuito'),
                      ),
                    ],
                    selected: {block.executionMode},
                    onSelectionChanged: (s) => _setModes(execution: s.first),
                  ),
                IconButton(
                  key: Key('block-remove-$keyPrefix-$index'),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Quitar bloque',
                  onPressed: () => editor.removeBlock(modelId, day, index),
                ),
              ],
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tile,
        Padding(
          padding: const EdgeInsets.only(left: Espacio.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (p, prescription) in block.prescriptions.indexed) ...[
                if (p > 0) const Divider(),
                RevealOnAdd(
                  target: 'prescription-$keyPrefix-$index-$p',
                  child: ListTile(
                    key: Key('prescription-$keyPrefix-$index-$p'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    onTap: readOnly
                        ? null
                        : () => _editPrescription(
                            context,
                            ref,
                            p,
                            prescription,
                            exerciseOf(prescription.exerciseId),
                          ),
                    title: Row(
                      spacing: Espacio.l,
                      children: [
                        Flexible(
                          child: Text(exerciseName(prescription.exerciseId)),
                        ),
                        if (prescription.sets.isNotEmpty)
                          Flexible(child: Text(setsSummary(prescription.sets))),
                      ],
                    ),
                    subtitle: _textOrNull(
                      [
                        if (prescription.timerId != null)
                          'Temporizador: ${timerLabel(prescription.timerId!)}',
                        if (prescription.barKg != null)
                          'Barra: ${formatNumber(prescription.barKg!)} kg',
                        if (prescription.note != null) prescription.note!,
                      ].join(' · '),
                    ),
                    trailing: readOnly
                        ? null
                        : IconButton(
                            key: Key(
                              'prescription-remove-$keyPrefix-$index-$p',
                            ),
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Quitar ejercicio',
                            onPressed: () => editor.removePrescription(
                              modelId,
                              day,
                              index,
                              p,
                            ),
                          ),
                  ),
                ),
              ],
              if (!readOnly)
                TextButton.icon(
                  key: Key('prescription-add-$keyPrefix-$index'),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar ejercicio'),
                  onPressed: () => _addExercise(context, ref),
                ),
              if (block.categoryId == wodCategoryId && !readOnly)
                TextButton.icon(
                  key: Key('wod-add-$keyPrefix-$index'),
                  icon: const Icon(Icons.local_fire_department_outlined),
                  label: const Text('Agregar WoD'),
                  onPressed: () => _addWod(context),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Whether the plan on screen is one the user can only look at (shared read-only by another coach, E8.10).
/// Every edit control below it disappears instead of being disabled.
class _ReadOnlyScope extends InheritedWidget {
  const _ReadOnlyScope({required this.readOnly, required super.child});

  final bool readOnly;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ReadOnlyScope>()?.readOnly ??
      false;

  @override
  bool updateShouldNotify(_ReadOnlyScope old) => old.readOnly != readOnly;
}

String _executionLabel(ExecutionMode m) => switch (m) {
  ExecutionMode.sequential => 'Secuencial',
  ExecutionMode.circuit => 'Circuito',
  ExecutionMode.timed => 'Con temporizador',
};
