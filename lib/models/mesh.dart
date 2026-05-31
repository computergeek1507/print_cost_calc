import 'dart:math' as math;

/// A simple 3D vector with the handful of operations the renderer needs.
class Vector3 {
  final double x, y, z;

  const Vector3(this.x, this.y, this.z);

  Vector3 operator +(Vector3 o) => Vector3(x + o.x, y + o.y, z + o.z);
  Vector3 operator -(Vector3 o) => Vector3(x - o.x, y - o.y, z - o.z);
  Vector3 operator *(double s) => Vector3(x * s, y * s, z * s);

  double dot(Vector3 o) => x * o.x + y * o.y + z * o.z;

  Vector3 cross(Vector3 o) => Vector3(
        y * o.z - z * o.y,
        z * o.x - x * o.z,
        x * o.y - y * o.x,
      );

  double get length => math.sqrt(x * x + y * y + z * z);

  Vector3 normalized() {
    final l = length;
    return l == 0 ? const Vector3(0, 0, 0) : Vector3(x / l, y / l, z / l);
  }
}

/// A single mesh triangle (three vertices, CCW winding).
class Triangle {
  final Vector3 a, b, c;
  const Triangle(this.a, this.b, this.c);

  /// Outward-facing unit normal computed from the vertex winding.
  Vector3 get normal => (b - a).cross(c - a).normalized();
}

/// An axis-aligned bounding box.
class Bounds {
  final Vector3 min, max;
  const Bounds(this.min, this.max);

  Vector3 get center => Vector3(
        (min.x + max.x) / 2,
        (min.y + max.y) / 2,
        (min.z + max.z) / 2,
      );

  /// Largest extent across the three axes.
  double get maxExtent => [
        max.x - min.x,
        max.y - min.y,
        max.z - min.z,
      ].reduce(math.max);
}

/// A triangle mesh plus its precomputed bounds.
class Mesh {
  final List<Triangle> triangles;
  final Bounds bounds;

  const Mesh(this.triangles, this.bounds);

  factory Mesh.fromTriangles(List<Triangle> triangles) {
    if (triangles.isEmpty) {
      return const Mesh([], Bounds(Vector3(0, 0, 0), Vector3(0, 0, 0)));
    }
    var minX = double.infinity, minY = double.infinity, minZ = double.infinity;
    var maxX = -double.infinity,
        maxY = -double.infinity,
        maxZ = -double.infinity;
    for (final t in triangles) {
      for (final v in [t.a, t.b, t.c]) {
        minX = math.min(minX, v.x);
        minY = math.min(minY, v.y);
        minZ = math.min(minZ, v.z);
        maxX = math.max(maxX, v.x);
        maxY = math.max(maxY, v.y);
        maxZ = math.max(maxZ, v.z);
      }
    }
    return Mesh(
      triangles,
      Bounds(Vector3(minX, minY, minZ), Vector3(maxX, maxY, maxZ)),
    );
  }

  /// Signed volume of the mesh in model units³ (mm³ by STL convention).
  /// Uses the tetrahedron sum; assumes a closed surface.
  double get volume {
    var v = 0.0;
    for (final t in triangles) {
      v += t.a.dot(t.b.cross(t.c)) / 6.0;
    }
    return v.abs();
  }
}
