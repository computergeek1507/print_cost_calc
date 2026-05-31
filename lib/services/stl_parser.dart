import 'dart:math' as math;
import 'dart:typed_data';

import '../models/material_profile.dart';
import '../models/mesh.dart';
import '../models/print_estimate.dart';
import '../models/printer_profile.dart';
import '../models/rate_settings.dart';
import 'flow_util.dart';

/// Parses STL files (binary or ASCII) into a [Mesh] and derives an estimated
/// [PrintEstimate]. STL is raw geometry, so material and time are approximate.
class StlParser {
  /// Parse [bytes] of an STL file into a [Mesh].
  static Mesh parseMesh(Uint8List bytes) {
    if (_isBinary(bytes)) {
      return _parseBinary(bytes);
    }
    return _parseAscii(String.fromCharCodes(bytes));
  }

  /// Build a full [PrintEstimate] from STL [bytes] using the active profiles.
  static PrintEstimate estimate(
    Uint8List bytes, {
    required MaterialProfile material,
    required PrinterProfile printer,
    required RateSettings rates,
  }) {
    final mesh = parseMesh(bytes);

    // Model volume (mm³) scaled by the solidity factor to approximate the
    // material actually deposited (walls + infill + top/bottom layers).
    final modelVolumeMm3 = mesh.volume;
    final solidity = (rates.solidityPercent / 100).clamp(0.0, 1.0);
    final effectiveVolumeMm3 = modelVolumeMm3 * solidity;

    final volumeCm3 = effectiveVolumeMm3 / 1000.0;
    final massG = volumeCm3 * material.densityGramsPerCm3;

    // Back-compute filament length for display from the effective volume.
    final r = material.filamentDiameterMm / 2.0;
    final crossSection = math.pi * r * r; // mm²
    final lengthMm =
        crossSection == 0 ? 0.0 : effectiveVolumeMm3 / crossSection;

    // Rough print-time estimate from the effective volumetric flow rate
    // (peak flow scaled by print efficiency to account for travel/accel/etc).
    final timeHours = effectiveVolumeMm3 /
        effectiveFlow(printer.flowRateMm3s, rates.printEfficiencyPercent) /
        3600.0;

    return PrintEstimate(
      filamentLengthMm: lengthMm,
      volumeCm3: volumeCm3,
      massG: massG,
      printTimeHours: timeHours,
      source: EstimateSource.stlEstimated,
      isTimeEstimated: true,
      mesh: mesh,
    );
  }

  /// A file is binary unless its declared triangle count matches the exact
  /// binary-STL size (84 + 50 * n). Avoids the "solid" prefix false-positive.
  static bool _isBinary(Uint8List bytes) {
    if (bytes.length < 84) return false;
    final triCount =
        ByteData.sublistView(bytes, 80, 84).getUint32(0, Endian.little);
    return bytes.length == 84 + triCount * 50;
  }

  static Mesh _parseBinary(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final triCount = data.getUint32(80, Endian.little);
    final triangles = <Triangle>[];
    var offset = 84;
    for (var i = 0; i < triCount; i++) {
      offset += 12; // skip the stored normal (3 floats)
      Vector3 readVertex() {
        final v = Vector3(
          data.getFloat32(offset, Endian.little),
          data.getFloat32(offset + 4, Endian.little),
          data.getFloat32(offset + 8, Endian.little),
        );
        offset += 12;
        return v;
      }

      final a = readVertex();
      final b = readVertex();
      final c = readVertex();
      offset += 2; // attribute byte count
      triangles.add(Triangle(a, b, c));
    }
    return Mesh.fromTriangles(triangles);
  }

  static Mesh _parseAscii(String text) {
    final triangles = <Triangle>[];
    final verts = <Vector3>[];
    final vertexRe = RegExp(
      r'vertex\s+(-?[\d.eE+]+)\s+(-?[\d.eE+]+)\s+(-?[\d.eE+]+)',
    );
    for (final match in vertexRe.allMatches(text)) {
      verts.add(Vector3(
        double.parse(match.group(1)!),
        double.parse(match.group(2)!),
        double.parse(match.group(3)!),
      ));
      if (verts.length == 3) {
        triangles.add(Triangle(verts[0], verts[1], verts[2]));
        verts.clear();
      }
    }
    return Mesh.fromTriangles(triangles);
  }
}
