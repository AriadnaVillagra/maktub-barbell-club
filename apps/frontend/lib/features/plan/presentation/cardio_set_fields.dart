import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maktub_core/maktub_core.dart';
import 'package:maktub_ui/maktub_ui.dart';

import '../domain/prescription_edit.dart';
import '../domain/prescription_metrics.dart';
import 'plan_labels.dart';

final _durationText = RegExp(r'^\d*:?\d{0,2}$');
final _decimalText = RegExp(r'^\d*[.,]?\d*$');

/// The targets of one cardio set (time, distance, pace, zone, calories), one field per metric of the exercise: two
/// columns when wide, stacked on a phone. [onChanged] gets the metric and its parsed value (null when blank).
class CardioSetFields extends StatelessWidget {
  const CardioSetFields({
    super.key,
    required this.set,
    required this.metrics,
    required this.fieldKey,
    required this.onChanged,
  });

  final PlanSet set;
  final List<Metric> metrics;

  /// Unique per set and rebuild, as `set-<metric cable>-<fieldKey>`.
  final String fieldKey;
  final void Function(Metric metric, num? value) onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth >= 360 ? 2 : 1;
      final width = (box.maxWidth - Espacio.s * (columns - 1)) / columns;
      return Wrap(
        spacing: Espacio.s,
        runSpacing: Espacio.s,
        children: [
          for (final m in metrics) SizedBox(width: width, child: _field(m)),
        ],
      );
    },
  );

  Widget _field(Metric metric) {
    final value = cardioTargetOf(set, metric);
    final isDuration = metric == Metric.time || metric == Metric.pace;
    return TextFormField(
      key: ValueKey('set-${metric.cable}-$fieldKey'),
      initialValue: value == null ? '' : (isDuration ? formatDuration(value) : formatNumber(value.toDouble())),
      keyboardType: isDuration ? TextInputType.datetime : const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        isDuration
            ? TextInputFormatter.withFunction((old, v) => _durationText.hasMatch(v.text) ? v : old)
            : metric == Metric.heartRateZone
            ? FilteringTextInputFormatter.digitsOnly
            : TextInputFormatter.withFunction((old, v) => _decimalText.hasMatch(v.text) ? v : old),
      ],
      decoration: InputDecoration(labelText: _label(metric)),
      onChanged: (t) => onChanged(metric, isDuration ? parseTypedDuration(t) : parseTypedNumber(t)),
    );
  }

  String _label(Metric metric) => switch (metric) {
    Metric.time => 'Tiempo (mm:ss)',
    Metric.distance => 'Distancia (m)',
    Metric.pace => 'Ritmo (mm:ss/km)',
    Metric.heartRateZone => 'Zona',
    _ => 'Calorías',
  };
}
