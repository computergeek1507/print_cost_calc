import 'dart:io';
import 'dart:math' as math;

/// Generates examples/sample_vase.gcode — a compact but real multi-layer
/// "twisted tower" toolpath used to demo the gcode 3D preview. The slicer
/// summary comments are computed from the path so the file is self-consistent.
///
/// Run from the project root:  dart run tool/generate_sample_gcode.dart
void main() {
  const cx = 100.0, cy = 100.0, half = 20.0;
  const layers = 150, layerHeight = 0.2, twistDeg = 1.2;
  final filamentArea = math.pi * 0.875 * 0.875; // 1.75mm filament cross-section
  final ePerMm = (layerHeight * 0.45) / filamentArea; // 0.45mm line width
  final base = <List<double>>[
    [-half, -half],
    [half, -half],
    [half, half],
    [-half, half],
  ];

  final sb = StringBuffer();
  void w(String s) => sb.writeln(s);
  w('; generated sample for print_cost_calc - twisted tower (vase mode)');
  w('; a compact but real multi-layer toolpath for the 3D preview');
  w('; regenerate with: dart run tool/generate_sample_gcode.dart');
  w('M104 S205');
  w('M140 S60');
  w('M109 S205');
  w('M190 S60');
  w('G90');
  w('M83');
  w('G28');
  w('G92 E0');

  // Travel to the first corner before extruding (so there's no stray line from
  // the homed origin to the model).
  final startX = cx - half, startY = cy - half;
  w('G1 Z${layerHeight.toStringAsFixed(2)} F600');
  w('G1 X${startX.toStringAsFixed(3)} Y${startY.toStringAsFixed(3)} F3000');
  var prevX = startX, prevY = startY, totalXY = 0.0;
  for (var layer = 0; layer < layers; layer++) {
    final z = (layer + 1) * layerHeight;
    w('G1 Z${z.toStringAsFixed(2)} F600');
    final ang = layer * twistDeg * math.pi / 180;
    final cs = math.cos(ang), sn = math.sin(ang);
    final pts = <List<double>>[];
    for (final b in base) {
      pts.add([cx + b[0] * cs - b[1] * sn, cy + b[0] * sn + b[1] * cs]);
    }
    pts.add(pts.first); // close the loop
    for (final p in pts) {
      final dx = p[0] - prevX, dy = p[1] - prevY;
      final seg = math.sqrt(dx * dx + dy * dy);
      totalXY += seg;
      final e = seg * ePerMm;
      w('G1 X${p[0].toStringAsFixed(3)} Y${p[1].toStringAsFixed(3)} '
          'E${e.toStringAsFixed(5)}');
      prevX = p[0];
      prevY = p[1];
    }
  }
  w('M104 S0');
  w('M140 S0');
  w('M84');

  final lenMm = totalXY * ePerMm;
  final volCm3 = lenMm * filamentArea / 1000;
  final massG = volCm3 * 1.24;
  final secs = (totalXY / 50).round(); // ~50 mm/s average
  final hh = secs ~/ 3600, mm = (secs % 3600) ~/ 60, ss = secs % 60;
  w('; filament used [mm] = ${lenMm.toStringAsFixed(1)}');
  w('; filament used [cm3] = ${volCm3.toStringAsFixed(2)}');
  w('; filament used [g] = ${massG.toStringAsFixed(2)}');
  w('; estimated printing time (normal mode) = ${hh}h ${mm}m ${ss}s');

  File('examples/sample_vase.gcode').writeAsStringSync(sb.toString());
  stdout.writeln('layers=$layers mm=${lenMm.toStringAsFixed(1)} '
      'cm3=${volCm3.toStringAsFixed(2)} g=${massG.toStringAsFixed(2)} '
      'time=${hh}h ${mm}m ${ss}s');
}
