import '../models/cost_breakdown.dart';
import '../models/material_profile.dart';
import '../models/print_estimate.dart';
import '../models/printer_profile.dart';
import '../models/rate_settings.dart';

/// Combines a [PrintEstimate] with the active profiles and rates to produce a
/// [CostBreakdown].
class CostCalculator {
  static CostBreakdown calculate({
    required PrintEstimate estimate,
    required MaterialProfile material,
    required PrinterProfile printer,
    required RateSettings rates,
    required double laborHours,
  }) {
    final massEffectiveG = estimate.massG * (1 + rates.wastePercent / 100);
    final materialCost = massEffectiveG * material.pricePerGram;

    final electricityCost = (printer.powerWatts / 1000) *
        estimate.printTimeHours *
        rates.electricityRatePerKwh;

    final machineCost = printer.costPerHour * estimate.printTimeHours;

    final laborCost = rates.laborRatePerHour * laborHours;

    final subtotal = materialCost + electricityCost + machineCost + laborCost;
    final marginAmount = subtotal * (rates.marginPercent / 100);

    return CostBreakdown(
      materialCost: materialCost,
      electricityCost: electricityCost,
      machineCost: machineCost,
      laborCost: laborCost,
      marginAmount: marginAmount,
    );
  }
}
