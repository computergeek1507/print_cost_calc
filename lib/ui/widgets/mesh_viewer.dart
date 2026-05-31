import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../models/mesh.dart';

/// Interactive 3D preview of a [Mesh] using a lightweight software renderer.
/// Drag to orbit, scroll/pinch to zoom. No native 3D dependencies.
class MeshViewer extends StatefulWidget {
  final Mesh mesh;
  const MeshViewer({super.key, required this.mesh});

  @override
  State<MeshViewer> createState() => _MeshViewerState();
}

class _MeshViewerState extends State<MeshViewer> {
  double _yaw = 0.6; // rotation about vertical axis
  double _pitch = -0.5; // rotation about horizontal axis
  double _zoom = 1.0;
  double _zoomStart = 1.0;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 280,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Listener(
          onPointerSignal: (event) {
            if (event is PointerScrollEvent) {
              setState(() {
                _zoom = (_zoom * (event.scrollDelta.dy < 0 ? 1.1 : 0.9))
                    .clamp(0.2, 8.0);
              });
            }
          },
          child: GestureDetector(
            onScaleStart: (_) => _zoomStart = _zoom,
            onScaleUpdate: (details) {
              setState(() {
                _yaw += details.focalPointDelta.dx * 0.01;
                _pitch += details.focalPointDelta.dy * 0.01;
                _pitch = _pitch.clamp(-math.pi / 2, math.pi / 2);
                if (details.scale != 1.0) {
                  _zoom = (_zoomStart * details.scale).clamp(0.2, 8.0);
                }
              });
            },
            child: CustomPaint(
              painter: _MeshPainter(
                mesh: widget.mesh,
                yaw: _yaw,
                pitch: _pitch,
                zoom: _zoom,
                modelColor: Theme.of(context).colorScheme.primary,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }
}

class _MeshPainter extends CustomPainter {
  final Mesh mesh;
  final double yaw, pitch, zoom;
  final Color modelColor;

  _MeshPainter({
    required this.mesh,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.modelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (mesh.triangles.isEmpty) return;

    final center = mesh.bounds.center;
    final extent = mesh.bounds.maxExtent;
    if (extent == 0) return;

    // Scale so the model roughly fills the viewport, then apply user zoom.
    final scale = (math.min(size.width, size.height) / extent) * 0.8 * zoom;
    final offset = Offset(size.width / 2, size.height / 2);

    final cosY = math.cos(yaw), sinY = math.sin(yaw);
    final cosP = math.cos(pitch), sinP = math.sin(pitch);

    // Light direction (toward viewer, slightly above).
    final light = Vector3(0.3, -0.6, 1.0).normalized();

    Vector3 rotate(Vector3 v) {
      final p = v - center;
      // Yaw about Y axis.
      final x1 = p.x * cosY + p.z * sinY;
      final z1 = -p.x * sinY + p.z * cosY;
      // Pitch about X axis.
      final y2 = p.y * cosP - z1 * sinP;
      final z2 = p.y * sinP + z1 * cosP;
      return Vector3(x1, y2, z2);
    }

    final faces = <_Face>[];
    for (final t in mesh.triangles) {
      final a = rotate(t.a);
      final b = rotate(t.b);
      final c = rotate(t.c);
      final depth = (a.z + b.z + c.z) / 3.0;
      // Flat shading from the rotated normal vs the light, with an ambient
      // floor so faces angled away stay readable rather than going black.
      final normal = (b - a).cross(c - a).normalized();
      final shade = (0.45 + 0.55 * normal.dot(light).abs()).clamp(0.0, 1.0);
      faces.add(_Face(
        Offset(offset.dx + a.x * scale, offset.dy - a.y * scale),
        Offset(offset.dx + b.x * scale, offset.dy - b.y * scale),
        Offset(offset.dx + c.x * scale, offset.dy - c.y * scale),
        depth,
        shade,
      ));
    }

    // Painter's algorithm: draw far triangles first.
    faces.sort((f1, f2) => f1.depth.compareTo(f2.depth));

    for (final f in faces) {
      final path = Path()
        ..moveTo(f.a.dx, f.a.dy)
        ..lineTo(f.b.dx, f.b.dy)
        ..lineTo(f.c.dx, f.c.dy)
        ..close();
      final color = Color.lerp(Colors.black, modelColor, f.shade)!;
      canvas.drawPath(path, Paint()..color = color);
      // Thin edge to define facets.
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.4,
      );
    }
  }

  @override
  bool shouldRepaint(_MeshPainter old) =>
      old.yaw != yaw ||
      old.pitch != pitch ||
      old.zoom != zoom ||
      old.mesh != mesh ||
      old.modelColor != modelColor;
}

class _Face {
  final Offset a, b, c;
  final double depth;
  final double shade;
  _Face(this.a, this.b, this.c, this.depth, this.shade);
}
