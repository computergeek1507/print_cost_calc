import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:print_cost_calc/services/stl_parser.dart';

/// 12 triangles of a unit cube [0,1]^3 with consistent outward winding.
/// Each entry is [v0, v1, v2], each vertex [x, y, z].
const _cubeTriangles = <List<List<double>>>[
  // bottom z=0
  [[0, 0, 0], [0, 1, 0], [1, 1, 0]],
  [[0, 0, 0], [1, 1, 0], [1, 0, 0]],
  // top z=1
  [[0, 0, 1], [1, 0, 1], [1, 1, 1]],
  [[0, 0, 1], [1, 1, 1], [0, 1, 1]],
  // front y=0
  [[0, 0, 0], [1, 0, 0], [1, 0, 1]],
  [[0, 0, 0], [1, 0, 1], [0, 0, 1]],
  // back y=1
  [[0, 1, 0], [0, 1, 1], [1, 1, 1]],
  [[0, 1, 0], [1, 1, 1], [1, 1, 0]],
  // left x=0
  [[0, 0, 0], [0, 0, 1], [0, 1, 1]],
  [[0, 0, 0], [0, 1, 1], [0, 1, 0]],
  // right x=1
  [[1, 0, 0], [1, 1, 0], [1, 1, 1]],
  [[1, 0, 0], [1, 1, 1], [1, 0, 1]],
];

Uint8List _binaryCube() {
  final builder = BytesBuilder();
  // 80-byte header
  builder.add(Uint8List(80));
  final count = ByteData(4)..setUint32(0, _cubeTriangles.length, Endian.little);
  builder.add(count.buffer.asUint8List());
  for (final tri in _cubeTriangles) {
    final tdata = ByteData(50);
    // normal (left zero), then 3 vertices
    var off = 12;
    for (final v in tri) {
      for (final coord in v) {
        tdata.setFloat32(off, coord, Endian.little);
        off += 4;
      }
    }
    // attribute byte count already zero
    builder.add(tdata.buffer.asUint8List());
  }
  return builder.toBytes();
}

String _asciiCube() {
  final sb = StringBuffer('solid cube\n');
  for (final tri in _cubeTriangles) {
    sb.writeln('  facet normal 0 0 0');
    sb.writeln('    outer loop');
    for (final v in tri) {
      sb.writeln('      vertex ${v[0]} ${v[1]} ${v[2]}');
    }
    sb.writeln('    endloop');
    sb.writeln('  endfacet');
  }
  sb.writeln('endsolid cube');
  return sb.toString();
}

void main() {
  test('parses binary STL and computes unit-cube volume', () {
    final mesh = StlParser.parseMesh(_binaryCube());
    expect(mesh.triangles.length, 12);
    expect(mesh.volume, closeTo(1.0, 1e-5));
    expect(mesh.bounds.maxExtent, closeTo(1.0, 1e-6));
  });

  test('parses ASCII STL and computes unit-cube volume', () {
    final bytes = Uint8List.fromList(_asciiCube().codeUnits);
    final mesh = StlParser.parseMesh(bytes);
    expect(mesh.triangles.length, 12);
    expect(mesh.volume, closeTo(1.0, 1e-5));
  });

  test('binary detection distinguishes the two formats', () {
    // ASCII cube should not be mistaken for binary (size won't match).
    final asciiBytes = Uint8List.fromList(_asciiCube().codeUnits);
    final asciiMesh = StlParser.parseMesh(asciiBytes);
    expect(asciiMesh.triangles.length, 12);
  });
}
