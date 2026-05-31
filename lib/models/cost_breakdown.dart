/// Itemized print cost. All values are in the configured currency.
class CostBreakdown {
  final double materialCost;
  final double electricityCost;
  final double machineCost;
  final double laborCost;

  /// Margin amount added on top of the subtotal.
  final double marginAmount;

  const CostBreakdown({
    required this.materialCost,
    required this.electricityCost,
    required this.machineCost,
    required this.laborCost,
    required this.marginAmount,
  });

  double get subtotal =>
      materialCost + electricityCost + machineCost + laborCost;

  double get total => subtotal + marginAmount;
}
