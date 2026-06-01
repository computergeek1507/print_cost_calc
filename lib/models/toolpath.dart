import 'mesh.dart' show Vector3, Bounds;

/// A single extruded line segment of a gcode toolpath.
class ToolpathSegment {
  final Vector3 a, b;
  const ToolpathSegment(this.a, this.b);
}

/// The extruding moves of a gcode file, for the 3D preview. Travel (non-
/// extruding) moves are not included.
class Toolpath {
  final List<ToolpathSegment> segments;
  final Bounds bounds;

  const Toolpath(this.segments, this.bounds);

  /// Cap on rendered segments — large prints are decimated so the interactive
  /// preview stays responsive. The bounds still reflect the full path.
  static const int maxSegments = 60000;

  factory Toolpath.fromSegments(List<ToolpathSegment> segs) {
    if (segs.isEmpty) {
      return const Toolpath([], Bounds(Vector3(0, 0, 0), Vector3(0, 0, 0)));
    }
    var minX = double.infinity, minY = double.infinity, minZ = double.infinity;
    var maxX = -double.infinity,
        maxY = -double.infinity,
        maxZ = -double.infinity;
    for (final s in segs) {
      for (final v in [s.a, s.b]) {
        if (v.x < minX) minX = v.x;
        if (v.y < minY) minY = v.y;
        if (v.z < minZ) minZ = v.z;
        if (v.x > maxX) maxX = v.x;
        if (v.y > maxY) maxY = v.y;
        if (v.z > maxZ) maxZ = v.z;
      }
    }
    final bounds =
        Bounds(Vector3(minX, minY, minZ), Vector3(maxX, maxY, maxZ));

    // Decimate evenly if the path is very large.
    if (segs.length > maxSegments) {
      final step = (segs.length / maxSegments).ceil();
      final decimated = <ToolpathSegment>[];
      for (var i = 0; i < segs.length; i += step) {
        decimated.add(segs[i]);
      }
      return Toolpath(decimated, bounds);
    }
    return Toolpath(segs, bounds);
  }
}
