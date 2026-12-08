import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maktub_core/maktub_core.dart';
import 'package:maktub_ui/maktub_ui.dart';

import '../domain/session_repository.dart';
import '../domain/set_write.dart';
import 'guided_page.dart';
import 'providers.dart';
import 'session_page.dart';
import 'session_set_dialogs.dart';

/// The coach's note of a prescription, under the exercise's name while training; nothing when it has none.
class PrescriptionNote extends StatelessWidget {
  const PrescriptionNote({super.key, required this.prescription});

  final Prescription prescription;

  @override
  Widget build(BuildContext context) => switch (prescription.note) {
    final note? when note.trim().isNotEmpty => Text(
      note,
      style: context.textos.bodyMedium?.copyWith(color: context.esquema.onSurfaceVariant),
    ),
    _ => const SizedBox.shrink(),
  };
}

/// "Nota del ejercicio" in the guided mode: asks whose note it is when the step has several athletes, then writes it on
/// their first set of the exercise, as the loads view does.
Future<void> writeGuidedExerciseNote(
  BuildContext context,
  WidgetRef ref, {
  required SessionDayData data,
  required LiveSession live,
  required int blockIndex,
  required int prescriptionIndex,
  required String exerciseId,
  required List<String> athleteIds,
}) async {
  final athleteId = athleteIds.length == 1
      ? athleteIds.single
      : await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('¿De quién es la nota?'),
            children: [
              for (final a in athleteIds)
                SimpleDialogOption(
                  key: Key('guided-note-athlete-$a'),
                  onPressed: () => Navigator.pop(context, a),
                  child: Text(athleteLabel(data, a)),
                ),
            ],
          ),
        );
  if (athleteId == null || !context.mounted) return;
  final record = recordOf(live, athleteId, blockIndex, prescriptionIndex, 0);
  final written = await showNoteDialog(
    context,
    title: 'Nota del ejercicio · ${athleteLabel(data, athleteId)}',
    note: record?.note,
  );
  if (written == null || written == (record?.note ?? '') || !context.mounted) return;
  final notifier = ref.read(sessionScreenProvider.notifier);
  final write = SetWrite.of(
    record,
    athleteId: athleteId,
    blockIndex: blockIndex,
    prescriptionIndex: prescriptionIndex,
    setIndex: 0,
    adjustment: ref.read(sessionScreenProvider).adjustmentsOf(athleteId).effectiveFor(exerciseId),
  ).withNote(written);
  await guardedGuided(context, () => notifier.writeSet(data.clubId, write));
}

/// "Nota de la sesión" in the guided mode: the same note the loads view writes.
Future<void> writeGuidedSessionNote(
  BuildContext context,
  WidgetRef ref, {
  required SessionDayData data,
  required LiveSession live,
  required String athleteId,
}) async {
  final note = live.session.note;
  final written = await showNoteDialog(context, title: 'Nota de la sesión', note: note);
  if (written == null || written == (note ?? '') || !context.mounted) return;
  await guardedGuided(
    context,
    () => ref.read(sessionScreenProvider.notifier).saveSessionNote(data.clubId, written, athleteId: athleteId),
  );
}
