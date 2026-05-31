import 'package:flutter_test/flutter_test.dart';
import 'package:print_cost_calc/models/material_profile.dart';
import 'package:print_cost_calc/models/print_estimate.dart';
import 'package:print_cost_calc/models/printer_profile.dart';
import 'package:print_cost_calc/models/rate_settings.dart';
import 'package:print_cost_calc/services/cost_calculator.dart';

void main() {
  test('computes each cost line and the total against hand math', () {
    const estimate = PrintEstimate(
      filamentLengthMm: 0,
      volumeCm3: 0,
      massG: 100, // grams
      printTimeHours: 2, // hours
      source: EstimateSource.gcodeMeasured,
      isTimeEstimated: false,
    );

    const material = MaterialProfile(
      name: 'PLA',
      densityGramsPerCm3: 1.24,
      spoolPrice: 20, // $20 / 1000 g => $0.02/g
      spoolWeightG: 1000,
    );

    const printer = PrinterProfile(
      name: 'Test',
      powerWatts: 200, // 0.2 kW
      purchasePrice: 1000,
      lifetimeHours: 2000, // depreciation $0.50/h
      maintenancePerHour: 0.10,
      flowRateMm3s: 5,
    );

    const rates = RateSettings(
      electricityRatePerKwh: 0.15,
      laborRatePerHour: 15,
      wastePercent: 10, // mass 100 -> 110g effective
      marginPercent: 20,
      currencySymbol: '\$',
    );

    final b = CostCalculator.calculate(
      estimate: estimate,
      material: material,
      printer: printer,
      rates: rates,
      laborHours: 0.5,
    );

    // material = 110 g * $0.02 = $2.20
    expect(b.materialCost, closeTo(2.20, 1e-9));
    // electricity = 0.2 kW * 2h * 0.15 = $0.06
    expect(b.electricityCost, closeTo(0.06, 1e-9));
    // machine = (1000/2000 + 0.10) * 2 = (0.5+0.1)*2 = $1.20
    expect(b.machineCost, closeTo(1.20, 1e-9));
    // labor = 15 * 0.5 = $7.50
    expect(b.laborCost, closeTo(7.50, 1e-9));
    // subtotal = 2.20 + 0.06 + 1.20 + 7.50 = 10.96
    expect(b.subtotal, closeTo(10.96, 1e-9));
    // margin = 10.96 * 0.20 = 2.192
    expect(b.marginAmount, closeTo(2.192, 1e-9));
    // total = 13.152
    expect(b.total, closeTo(13.152, 1e-9));
  });
}
