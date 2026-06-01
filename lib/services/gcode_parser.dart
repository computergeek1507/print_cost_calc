import 'dart:math' as math;

import '../models/material_profile.dart';
import '../models/mesh.dart' show Vector3;
import '../models/print_estimate.dart';
import '../models/printer_profile.dart';
import '../models/rate_settings.dart';
import '../models/toolpath.dart';
import 'flow_util.dart';

/// Parses gcode into a [PrintEstimate]. Prefers slicer comment metadata
/// (accurate), falling back to summing extrusion moves.
class GcodeParser {
  static PrintEstimate estimate(
    String gcode, {
    required MaterialProfile material,
    required PrinterProfile printer,
    required RateSettings rates,
  }) {
    // --- Filament from comments -------------------------------------------
    double? massG = _firstDouble(gcode, [
      RegExp(r'filament\s+used\s*\[g\]\s*=\s*([\d.]+)', caseSensitive: false),
      RegExp(r'total\s+filament\s+used\s*\[g\]\s*=\s*([\d.]+)',
          caseSensitive: false),
    ]);

    double? volumeCm3 = _firstDouble(gcode, [
      RegExp(r'filament\s+used\s*\[cm3\]\s*=\s*([\d.]+)', caseSensitive: false),
    ]);

    double? lengthMm = _firstDouble(gcode, [
      RegExp(r'filament\s+used\s*\[mm\]\s*=\s*([\d.]+)', caseSensitive: false),
    ]);

    // Cura: ";Filament used: 1.234m" (meters).
    final curaMeters = _firstDouble(gcode, [
      RegExp(r'Filament\s+used:\s*([\d.]+)\s*m', caseSensitive: false),
    ]);
    if (curaMeters != null) lengthMm ??= curaMeters * 1000.0;

    final r = material.filamentDiameterMm / 2.0;
    final crossSection = math.pi * r * r; // mm²

    // Single pass over the moves: builds the toolpath (for the preview) and the
    // summed extrusion length (used as a filament fallback when no comments).
    final moves = _parseMoves(gcode);

    // If we have no comment-based filament value at all, sum the extrusion.
    if (massG == null && volumeCm3 == null && lengthMm == null) {
      lengthMm = moves.extrusionMm;
    }

    // Reconcile length / volume / mass, deriving whatever is missing.
    if (volumeCm3 == null && lengthMm != null) {
      volumeCm3 = (lengthMm * crossSection) / 1000.0;
    }
    if (massG == null && volumeCm3 != null) {
      massG = volumeCm3 * material.densityGramsPerCm3;
    }
    if (volumeCm3 == null && massG != null) {
      volumeCm3 = material.densityGramsPerCm3 == 0
          ? 0
          : massG / material.densityGramsPerCm3;
    }
    if (lengthMm == null && volumeCm3 != null) {
      lengthMm = crossSection == 0 ? 0 : (volumeCm3 * 1000.0) / crossSection;
    }

    volumeCm3 ??= 0;
    massG ??= 0;
    lengthMm ??= 0;

    // --- Print time -------------------------------------------------------
    double? timeHours = _parseTime(gcode);
    bool timeEstimated = false;
    if (timeHours == null) {
      // No slicer time: fall back to the volume-based estimate.
      final flow =
          effectiveFlow(printer.flowRateMm3s, rates.printEfficiencyPercent);
      timeHours = (volumeCm3 * 1000.0) / flow / 3600.0;
      timeEstimated = true;
    }

    return PrintEstimate(
      filamentLengthMm: lengthMm,
      volumeCm3: volumeCm3,
      massG: massG,
      printTimeHours: timeHours,
      source: EstimateSource.gcodeMeasured,
      isTimeEstimated: timeEstimated,
      mesh: null,
      toolpath: moves.toolpath,
    );
  }

  static double? _firstDouble(String text, List<RegExp> patterns) {
    for (final p in patterns) {
      final m = p.firstMatch(text);
      if (m != null) return double.tryParse(m.group(1)!);
    }
    return null;
  }

  /// Parse a print-time estimate (in hours) from common slicer comments.
  static double? _parseTime(String gcode) {
    // Cura: ";TIME:3600" (seconds).
    final curaTime =
        RegExp(r'TIME:\s*(\d+)', caseSensitive: false).firstMatch(gcode);
    if (curaTime != null) {
      return int.parse(curaTime.group(1)!) / 3600.0;
    }

    // PrusaSlicer/Orca: "estimated printing time (normal mode) = 1h 2m 3s".
    final prusa = RegExp(
      r'estimated\s+printing\s+time[^=]*=\s*([0-9hmsd \t]+)',
      caseSensitive: false,
    ).firstMatch(gcode);
    if (prusa != null) {
      final secs = _parseHms(prusa.group(1)!);
      if (secs != null) return secs / 3600.0;
    }
    return null;
  }

  /// Parse a "1d 2h 3m 4s" style duration into seconds.
  static double? _parseHms(String s) {
    final re = RegExp(r'(\d+)\s*([dhms])', caseSensitive: false);
    var total = 0.0;
    var found = false;
    for (final m in re.allMatches(s)) {
      found = true;
      final value = int.parse(m.group(1)!);
      switch (m.group(2)!.toLowerCase()) {
        case 'd':
          total += value * 86400;
          break;
        case 'h':
          total += value * 3600;
          break;
        case 'm':
          total += value * 60;
          break;
        case 's':
          total += value.toDouble();
          break;
      }
    }
    return found ? total : null;
  }

  /// Parse every move once: track the X/Y/Z position and extrusion to build the
  /// extruding [Toolpath] (for the preview) and sum the filament length (mm).
  /// Honors absolute/relative position (G90/G91) and extrusion (M82/M83), and
  /// G92 axis resets.
  static _Moves _parseMoves(String gcode) {
    var relativeE = false;
    var relativeXYZ = false;
    var lastE = 0.0;
    var x = 0.0, y = 0.0, z = 0.0;
    var total = 0.0;
    final segments = <ToolpathSegment>[];

    for (final rawLine in gcode.split('\n')) {
      final line = _stripComment(rawLine).trim();
      if (line.isEmpty) continue;
      final cmd = _word(line);
      if (cmd == null) continue;

      if (cmd == 'M83') {
        relativeE = true;
        continue;
      }
      if (cmd == 'M82') {
        relativeE = false;
        continue;
      }
      if (cmd == 'G91') {
        relativeXYZ = true;
        continue;
      }
      if (cmd == 'G90') {
        relativeXYZ = false;
        continue;
      }
      if (cmd == 'G92') {
        final e = _param(line, 'E');
        if (e != null) lastE = e;
        final gx = _param(line, 'X');
        if (gx != null) x = gx;
        final gy = _param(line, 'Y');
        if (gy != null) y = gy;
        final gz = _param(line, 'Z');
        if (gz != null) z = gz;
        continue;
      }
      if (cmd == 'G0' || cmd == 'G1') {
        final px = _param(line, 'X');
        final py = _param(line, 'Y');
        final pz = _param(line, 'Z');
        final pe = _param(line, 'E');

        final nx = px == null ? x : (relativeXYZ ? x + px : px);
        final ny = py == null ? y : (relativeXYZ ? y + py : py);
        final nz = pz == null ? z : (relativeXYZ ? z + pz : pz);

        var extruding = false;
        if (pe != null) {
          if (relativeE) {
            if (pe > 0) {
              total += pe;
              extruding = true;
            }
          } else {
            final delta = pe - lastE;
            if (delta > 0) {
              total += delta;
              extruding = true;
            }
            lastE = pe;
          }
        }

        if (extruding && (nx != x || ny != y || nz != z)) {
          segments
              .add(ToolpathSegment(Vector3(x, y, z), Vector3(nx, ny, nz)));
        }
        x = nx;
        y = ny;
        z = nz;
      }
    }
    return _Moves(total, Toolpath.fromSegments(segments));
  }

  static String _stripComment(String line) {
    final i = line.indexOf(';');
    return i < 0 ? line : line.substring(0, i);
  }

  static String? _word(String line) {
    final m = RegExp(r'^([A-Za-z]\d+)').firstMatch(line);
    return m?.group(1)!.toUpperCase();
  }

  static double? _param(String line, String letter) {
    final m = RegExp('$letter(-?[\\d.]+)', caseSensitive: false)
        .firstMatch(line);
    return m == null ? null : double.tryParse(m.group(1)!);
  }
}

/// Result of a single pass over the gcode moves.
class _Moves {
  final double extrusionMm;
  final Toolpath toolpath;
  _Moves(this.extrusionMm, this.toolpath);
}
