import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maktub_core/maktub_core.dart';
import 'package:maktub_ui/maktub_ui.dart';

import '../../atletas/presentation/providers.dart' show todayProvider;
import 'providers.dart';

/// Says that the plan on screen went past its four weeks: it stays on the last one until another is assigned.
/// Nothing while it runs.
class PlanEndedNotice extends ConsumerWidget {
  const PlanEndedNotice({super.key, required this.data});

  final SessionDayData data;

  static const message =
      'Este plan terminó sus $planCycleWeeks semanas. Podés completar los días pendientes hasta que haya uno nuevo.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ended = UbicacionEnCiclo.planTerminado(
      inicio: data.location.startDate,
      fecha: ref.watch(todayProvider),
    );
    if (!ended) return const SizedBox.shrink();
    return Text(
      message,
      key: const Key('plan-ended'),
      style: context.textos.bodySmall!.copyWith(
        color: context.esquema.onSurfaceVariant,
      ),
    );
  }
}
