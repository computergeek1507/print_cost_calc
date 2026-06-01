import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:print_cost_calc/models/material_profile.dart';
import 'package:print_cost_calc/models/printer_profile.dart';
import 'package:print_cost_calc/models/rate_settings.dart';
import 'package:print_cost_calc/models/print_estimate.dart';
import 'package:print_cost_calc/services/gcode_parser.dart';
import 'package:print_cost_calc/services/stl_parser.dart';

/// Unit cube triangles (consistent outward winding), scaled to build a box.
const _cube = <List<List<double>>>[
  [[0, 0, 0], [0, 1, 0], [1, 1, 0]],
  [[0, 0, 0], [1, 1, 0], [1, 0, 0]],
  [[0, 0, 1], [1, 0, 1], [1, 1, 1]],
  [[0, 0, 1], [1, 1, 1], [0, 1, 1]],
  [[0, 0, 0], [1, 0, 0], [1, 0, 1]],
  [[0, 0, 0], [1, 0, 1], [0, 0, 1]],
  [[0, 1, 0], [0, 1, 1], [1, 1, 1]],
  [[0, 1, 0], [1, 1, 1], [1, 1, 0]],
  [[0, 0, 0], [0, 0, 1], [0, 1, 1]],
  [[0, 0, 0], [0, 1, 1], [0, 1, 0]],
  [[1, 0, 0], [1, 1, 0], [1, 1, 1]],
  [[1, 0, 0], [1, 1, 1], [1, 0, 1]],
];

Uint8List _binaryBox(double mm) {
  final b = BytesBuilder();
  b.add(Uint8List(80));
  b.add((ByteData(4)..setUint32(0, _cube.length, Endian.little))
      .buffer
      .asUint8List());
  for (final tri in _cube) {
    final t = ByteData(50);
    var off = 12;
    for (final v in tri) {
      for (final coord in v) {
        t.setFloat32(off, coord * mm, Endian.little);
        off += 4;
      }
    }
    b.add(t.buffer.asUint8List());
  }
  return b.toBytes();
}

void main() {
  test('STL estimate for a 30mm cube is realistic and writes a sample file',
      () {
    const material = MaterialProfile(
      name: 'PLA',
      densityGramsPerCm3: 1.24,
      spoolPrice: 20,
      spoolWeightG: 1000,
    );
    const printer = PrinterProfile(
      name: 'Generic FDM',
      powerWatts: 200,
      purchasePrice: 300,
      lifetimeHours: 2000,
      maintenancePerHour: 0.05,
      flowRateMm3s: 5,
    );
    const rates = RateSettings(); // solidity 25%, efficiency 40%

    final bytes = _binaryBox(30); // 30mm cube => 27,000 mm³ solid
    // Save a sample file the user can load in the GUI.
    Directory('examples').createSync(recursive: true);
    File('examples/cube_30mm.stl').writeAsBytesSync(bytes);

    final est = StlParser.estimate(bytes,
        material: material, printer: printer, rates: rates);

    final minutes = est.printTimeHours * 60;
    // 27000 * 0.25 = 6750 mm³ material; / (5*0.40=2) / 3600 = 0.9375h ≈ 56 min
    // ignore: avoid_print
    print('30mm cube => mass ${est.massG.toStringAsFixed(1)} g, '
        'time ${minutes.toStringAsFixed(0)} min '
        '(was ~${(minutes * 0.4).toStringAsFixed(0)} min before the fix)');

    expect(est.massG, closeTo(6750 / 1000 * 1.24, 0.01)); // ≈8.37 g
    expect(minutes, closeTo(56.25, 0.5)); // realistic for ~8g
  });

  test('bundled sample gcode parses to measured values and a toolpath', () {
    final gcode = File('examples/sample_vase.gcode').readAsStringSync();
    final est = GcodeParser.estimate(
      gcode,
      material: const MaterialProfile(
        name: 'PLA',
        densityGramsPerCm3: 1.24,
        spoolPrice: 20,
        spoolWeightG: 1000,
      ),
      printer: const PrinterProfile(
        name: 'Generic FDM',
        powerWatts: 200,
        purchasePrice: 300,
        lifetimeHours: 2000,
        maintenancePerHour: 0.05,
        flowRateMm3s: 5,
      ),
      rates: const RateSettings(),
    );

    // Values come straight from the slicer comments in the generated sample.
    expect(est.source, EstimateSource.gcodeMeasured);
    expect(est.isTimeEstimated, false);
    expect(est.massG, closeTo(2.69, 0.001));
    expect(est.volumeCm3, closeTo(2.17, 0.001));
    expect(est.filamentLengthMm, closeTo(901.3, 0.001));
    expect(est.printTimeHours, closeTo((8 * 60 + 2) / 3600, 1e-6));
    // ~150 layers of extruding moves (the opening zero-length move is skipped).
    expect(est.toolpath, isNotNull);
    expect(est.toolpath!.segments.length, 749);
  });
}
