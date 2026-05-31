/// A 3D printer profile used for electricity, machine-wear and time estimation.
class PrinterProfile {
  final String name;

  /// Average power draw while printing, in watts.
  final double powerWatts;

  /// Purchase price of the printer, in the configured currency.
  final double purchasePrice;

  /// Expected service life in print hours (for depreciation).
  final double lifetimeHours;

  /// Maintenance cost per print hour (consumables, nozzles, belts, ...).
  final double maintenancePerHour;

  /// Effective volumetric flow rate in mm³/s, used to roughly estimate print
  /// time from material volume (for STL, or gcode without a time estimate).
  final double flowRateMm3s;

  const PrinterProfile({
    required this.name,
    required this.powerWatts,
    required this.purchasePrice,
    required this.lifetimeHours,
    required this.maintenancePerHour,
    required this.flowRateMm3s,
  });

  /// Machine cost per print hour: depreciation + maintenance.
  double get costPerHour =>
      (lifetimeHours == 0 ? 0 : purchasePrice / lifetimeHours) +
      maintenancePerHour;

  PrinterProfile copyWith({
    String? name,
    double? powerWatts,
    double? purchasePrice,
    double? lifetimeHours,
    double? maintenancePerHour,
    double? flowRateMm3s,
  }) {
    return PrinterProfile(
      name: name ?? this.name,
      powerWatts: powerWatts ?? this.powerWatts,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      lifetimeHours: lifetimeHours ?? this.lifetimeHours,
      maintenancePerHour: maintenancePerHour ?? this.maintenancePerHour,
      flowRateMm3s: flowRateMm3s ?? this.flowRateMm3s,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'powerWatts': powerWatts,
        'purchasePrice': purchasePrice,
        'lifetimeHours': lifetimeHours,
        'maintenancePerHour': maintenancePerHour,
        'flowRateMm3s': flowRateMm3s,
      };

  factory PrinterProfile.fromJson(Map<String, dynamic> json) {
    return PrinterProfile(
      name: json['name'] as String,
      powerWatts: (json['powerWatts'] as num).toDouble(),
      purchasePrice: (json['purchasePrice'] as num).toDouble(),
      lifetimeHours: (json['lifetimeHours'] as num).toDouble(),
      maintenancePerHour: (json['maintenancePerHour'] as num).toDouble(),
      flowRateMm3s: (json['flowRateMm3s'] as num).toDouble(),
    );
  }
}
