/// A filament/material profile used for cost and mass estimation.
class MaterialProfile {
  final String name;

  /// Material density in grams per cm³ (e.g. PLA ≈ 1.24).
  final double densityGramsPerCm3;

  /// Purchase price of one spool, in the configured currency.
  final double spoolPrice;

  /// Net weight of filament on one spool, in grams (e.g. 1000).
  final double spoolWeightG;

  /// Filament diameter in mm (used to convert extruded length ↔ volume).
  final double filamentDiameterMm;

  const MaterialProfile({
    required this.name,
    required this.densityGramsPerCm3,
    required this.spoolPrice,
    required this.spoolWeightG,
    this.filamentDiameterMm = 1.75,
  });

  /// Price per gram of filament.
  double get pricePerGram => spoolWeightG == 0 ? 0 : spoolPrice / spoolWeightG;

  MaterialProfile copyWith({
    String? name,
    double? densityGramsPerCm3,
    double? spoolPrice,
    double? spoolWeightG,
    double? filamentDiameterMm,
  }) {
    return MaterialProfile(
      name: name ?? this.name,
      densityGramsPerCm3: densityGramsPerCm3 ?? this.densityGramsPerCm3,
      spoolPrice: spoolPrice ?? this.spoolPrice,
      spoolWeightG: spoolWeightG ?? this.spoolWeightG,
      filamentDiameterMm: filamentDiameterMm ?? this.filamentDiameterMm,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'densityGramsPerCm3': densityGramsPerCm3,
        'spoolPrice': spoolPrice,
        'spoolWeightG': spoolWeightG,
        'filamentDiameterMm': filamentDiameterMm,
      };

  factory MaterialProfile.fromJson(Map<String, dynamic> json) {
    return MaterialProfile(
      name: json['name'] as String,
      densityGramsPerCm3: (json['densityGramsPerCm3'] as num).toDouble(),
      spoolPrice: (json['spoolPrice'] as num).toDouble(),
      spoolWeightG: (json['spoolWeightG'] as num).toDouble(),
      filamentDiameterMm:
          (json['filamentDiameterMm'] as num?)?.toDouble() ?? 1.75,
    );
  }
}
