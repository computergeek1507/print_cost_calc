import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../models/mesh.dart' show Vector3;
import '../../models/toolpath.dart';

/// Interactive 3D preview of a gcode [Toolpath]. Extruding moves are drawn as
/// line segments coloured by layer height. Drag to orbit, scroll/pinch to zoom.
class ToolpathViewer extends StatefulWidget {
  final Toolpath toolpath;
  const ToolpathViewer({super.key, required this.toolpath});

  @override
  State<ToolpathViewer> createState() => _ToolpathViewerState();
}

class _ToolpathViewerState extends State<ToolpathViewer> {
  double _yaw = 0.6;
  double _pitch = -0.9; // look down at the bed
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
              painter: _ToolpathPainter(
                toolpath: widget.toolpath,
                yaw: _yaw,
                pitch: _pitch,
                zoom: _zoom,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolpathPainter extends CustomPainter {
  final Toolpath toolpath;
  final double yaw, pitch, zoom;

  _ToolpathPainter({
    required this.toolpath,
    required this.yaw,
    required this.pitch,
    required this.zoom,
  });

  // Layer-height colour ramp (low -> high), giving a slicer-like look.
  static const _low = Color(0xFF3949AB); // indigo
  static const _high = Color(0xFF26C6DA); // cyan
  static const _bands = 24;

  @override
  void paint(Canvas canvas, Size size) {
    final segs = toolpath.segments;
    if (segs.isEmpty) return;

    final b = toolpath.bounds;
    final extent = b.maxExtent;
    if (extent == 0) return;

    // Remap so the print's Z (height) is the viewer's vertical axis, then
    // centre on the model. Yaw spins about the vertical axis (turntable).
    final cx = (b.min.x + b.max.x) / 2;
    final cy = (b.min.y + b.max.y) / 2;
    final cz = (b.min.z + b.max.z) / 2;

    final cosY = math.cos(yaw), sinY = math.sin(yaw);
    final cosP = math.cos(pitch), sinP = math.sin(pitch);

    final scale = (math.min(size.width, size.height) / extent) * 0.8 * zoom;
    final ox = size.width / 2, oy = size.height / 2;

    Offset project(Vector3 v) {
      // remap (x, y, z) -> vertical is z
      final px = v.x - cx;
      final py = v.z - cz; // up
      final pz = v.y - cy; // depth
      // yaw about vertical (y) axis
      final x1 = px * cosY + pz * sinY;
      final z1 = -px * sinY + pz * cosY;
      // pitch about x axis
      final y2 = py * cosP - z1 * sinP;
      return Offset(ox + x1 * scale, oy - y2 * scale);
    }

    final zMin = b.min.z, zMax = b.max.z;
    final zRange = (zMax - zMin).abs() < 1e-9 ? 1.0 : (zMax - zMin);

    // Bucket segments into colour bands by height; one Path per band keeps the
    // draw calls constant regardless of segment count.
    final paths = List.generate(_bands, (_) => Path());
    for (final s in segs) {
      final zAvg = (s.a.z + s.b.z) / 2;
      var band = (((zAvg - zMin) / zRange) * (_bands - 1)).round();
      if (band < 0) band = 0;
      if (band > _bands - 1) band = _bands - 1;
      final p1 = project(s.a);
      final p2 = project(s.b);
      paths[band]
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy);
    }

    for (var i = 0; i < _bands; i++) {
      final t = _bands == 1 ? 0.0 : i / (_bands - 1);
      final paint = Paint()
        ..color = Color.lerp(_low, _high, t)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(paths[i], paint);
    }
  }

  @override
  bool shouldRepaint(_ToolpathPainter old) =>
      old.yaw != yaw ||
      old.pitch != pitch ||
      old.zoom != zoom ||
      old.toolpath != toolpath;
}
