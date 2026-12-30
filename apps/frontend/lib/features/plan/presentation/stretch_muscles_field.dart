import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maktub_ui/maktub_ui.dart';

import '../../catalogo/presentation/exercise_catalog_providers.dart';

/// "Músculos a estirar": one chip per muscle group of the catalog, several can be chosen. [onChanged] gets the
/// chosen ids in catalog order.
class StretchMusclesField extends ConsumerWidget {
  const StretchMusclesField({super.key, required this.selectedIds, required this.onChanged});

  final Set<String> selectedIds;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(muscleGroupsProvider).value ?? const [];
    return Column(
      key: const Key('prescription-muscles-field'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Músculos a estirar', style: context.textos.titleSmall),
        const SizedBox(height: Espacio.s),
        Wrap(
          spacing: Espacio.s,
          runSpacing: Espacio.s,
          children: [
            for (final g in groups)
              FilterChip(
                key: ValueKey('stretch-muscle-${g.id}'),
                label: Text(g.name),
                selected: selectedIds.contains(g.id),
                onSelected: (on) => onChanged([
                  for (final other in groups)
                    if (other.id == g.id ? on : selectedIds.contains(other.id)) other.id,
                ]),
              ),
          ],
        ),
      ],
    );
  }
}
