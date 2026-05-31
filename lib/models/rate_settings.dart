/// Global rate/markup settings shared across all prints.
class RateSettings {
  /// Electricity price per kWh, in the configured currency.
  final double electricityRatePerKwh;

  /// Labor rate per hour, in the configured currency.
  final double laborRatePerHour;

  /// Failure/waste allowance applied to material mass, as a percentage.
  final double wastePercent;

  /// Profit margin applied to the subtotal, as a percentage.
  final double marginPercent;

  /// For STL: fraction of the model's solid volume actually filled with
  /// material (walls + infill + top/bottom), as a percentage. Rough estimate.
  final double solidityPercent;

  /// For time estimation: the fraction of the printer's peak volumetric flow
  /// rate actually achieved on average over a whole print, as a percentage.
  /// Accounts for travel moves, acceleration, and slower perimeter passes —
  /// real prints run well below peak flow. Lower value => longer estimated time.
  final double printEfficiencyPercent;

  /// Currency symbol used purely for display (no conversion).
  final String currencySymbol;

  const RateSettings({
    this.electricityRatePerKwh = 0.15,
    this.laborRatePerHour = 15.0,
    this.wastePercent = 5.0,
    this.marginPercent = 0.0,
    this.solidityPercent = 25.0,
    this.printEfficiencyPercent = 40.0,
    this.currencySymbol = '\$',
  });

  RateSettings copyWith({
    double? electricityRatePerKwh,
    double? laborRatePerHour,
    double? wastePercent,
    double? marginPercent,
    double? solidityPercent,
    double? printEfficiencyPercent,
    String? currencySymbol,
  }) {
    return RateSettings(
      electricityRatePerKwh:
          electricityRatePerKwh ?? this.electricityRatePerKwh,
      laborRatePerHour: laborRatePerHour ?? this.laborRatePerHour,
      wastePercent: wastePercent ?? this.wastePercent,
      marginPercent: marginPercent ?? this.marginPercent,
      solidityPercent: solidityPercent ?? this.solidityPercent,
      printEfficiencyPercent:
          printEfficiencyPercent ?? this.printEfficiencyPercent,
      currencySymbol: currencySymbol ?? this.currencySymbol,
    );
  }

  Map<String, dynamic> toJson() => {
        'electricityRatePerKwh': electricityRatePerKwh,
        'laborRatePerHour': laborRatePerHour,
        'wastePercent': wastePercent,
        'marginPercent': marginPercent,
        'solidityPercent': solidityPercent,
        'printEfficiencyPercent': printEfficiencyPercent,
        'currencySymbol': currencySymbol,
      };

  factory RateSettings.fromJson(Map<String, dynamic> json) {
    return RateSettings(
      electricityRatePerKwh:
          (json['electricityRatePerKwh'] as num?)?.toDouble() ?? 0.15,
      laborRatePerHour: (json['laborRatePerHour'] as num?)?.toDouble() ?? 15.0,
      wastePercent: (json['wastePercent'] as num?)?.toDouble() ?? 5.0,
      marginPercent: (json['marginPercent'] as num?)?.toDouble() ?? 0.0,
      solidityPercent: (json['solidityPercent'] as num?)?.toDouble() ?? 25.0,
      printEfficiencyPercent:
          (json['printEfficiencyPercent'] as num?)?.toDouble() ?? 40.0,
      currencySymbol: json['currencySymbol'] as String? ?? '\$',
    );
  }
}
