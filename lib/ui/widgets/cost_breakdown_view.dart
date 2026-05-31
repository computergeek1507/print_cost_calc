import 'package:flutter/material.dart';

import '../../models/cost_breakdown.dart';

/// Itemized cost table with subtotal, margin and total.
class CostBreakdownView extends StatelessWidget {
  final CostBreakdown breakdown;
  final String currency;
  final double marginPercent;

  const CostBreakdownView({
    super.key,
    required this.breakdown,
    required this.currency,
    required this.marginPercent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String money(double v) => '$currency${v.toStringAsFixed(2)}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cost breakdown', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            _row(context, 'Material', money(breakdown.materialCost)),
            _row(context, 'Electricity', money(breakdown.electricityCost)),
            _row(context, 'Machine wear', money(breakdown.machineCost)),
            _row(context, 'Labor', money(breakdown.laborCost)),
            const Divider(height: 20),
            _row(context, 'Subtotal', money(breakdown.subtotal)),
            if (marginPercent != 0)
              _row(
                context,
                'Margin (${marginPercent.toStringAsFixed(0)}%)',
                money(breakdown.marginAmount),
              ),
            const Divider(height: 20),
            _row(
              context,
              'Total',
              money(breakdown.total),
              emphasize: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value,
      {bool emphasize = false}) {
    final style = emphasize
        ? Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.bold)
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style ??
              const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
