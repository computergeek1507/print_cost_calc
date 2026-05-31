import 'package:flutter/material.dart';

import '../../models/print_estimate.dart';

/// Shows the parsed material/time figures with a measured-vs-estimated badge.
class EstimateSummaryView extends StatelessWidget {
  final PrintEstimate estimate;
  const EstimateSummaryView({super.key, required this.estimate});

  @override
  Widget build(BuildContext context) {
    final measured = estimate.source == EstimateSource.gcodeMeasured;
    final theme = Theme.of(context);

    String fmtTime(double hours) {
      final totalMinutes = (hours * 60).round();
      final h = totalMinutes ~/ 60;
      final m = totalMinutes % 60;
      return h > 0 ? '${h}h ${m}m' : '${m}m';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Estimate', style: theme.textTheme.titleMedium),
                const Spacer(),
                _Badge(
                  label: measured ? 'Measured (gcode)' : 'Estimated (STL)',
                  color: measured ? Colors.green : Colors.orange,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _row('Filament length',
                '${(estimate.filamentLengthMm / 1000).toStringAsFixed(2)} m'),
            _row('Material volume',
                '${estimate.volumeCm3.toStringAsFixed(2)} cm³'),
            _row('Material mass', '${estimate.massG.toStringAsFixed(1)} g'),
            _row(
              'Print time',
              fmtTime(estimate.printTimeHours) +
                  (estimate.isTimeEstimated ? '  (estimated)' : ''),
            ),
            if (estimate.isTimeEstimated) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 16, color: theme.colorScheme.outline),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Print time is a rough estimate from material volume — '
                      'electricity and machine cost are approximate.',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.outline),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
