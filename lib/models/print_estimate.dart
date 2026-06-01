import 'mesh.dart';
import 'toolpath.dart';

/// Where a [PrintEstimate]'s figures came from.
enum EstimateSource {
  /// Parsed from gcode — filament use is the slicer's actual value.
  gcodeMeasured,

  /// Derived from STL geometry — material and time are approximations.
  stlEstimated,
}

/// The parsed/derived material and time figures for one model file.
class PrintEstimate {
  /// Length of filament consumed, in mm.
  final double filamentLengthMm;

  /// Material volume, in cm³.
  final double volumeCm3;

  /// Material mass, in grams.
  final double massG;

  /// Estimated print time, in hours.
  final double printTimeHours;

  final EstimateSource source;

  /// True when [printTimeHours] is a rough estimate rather than a slicer value.
  final bool isTimeEstimated;

  /// Mesh for the 3D preview (STL only; null for gcode).
  final Mesh? mesh;

  /// Extruded toolpath for the 3D preview (gcode only; null for STL).
  final Toolpath? toolpath;

  const PrintEstimate({
    required this.filamentLengthMm,
    required this.volumeCm3,
    required this.massG,
    required this.printTimeHours,
    required this.source,
    required this.isTimeEstimated,
    this.mesh,
    this.toolpath,
  });
}
