import 'dart:math' as math;
import 'package:flutter/material.dart';

/// True 3D tumbling cube dice matching Ludo King's roll animation (pops up & spins in 3D).
class AnimatedDiceWidget extends StatefulWidget {
  final bool isRolling;
  final int finalValue;
  final VoidCallback? onRoll;
  final bool canRoll;
  final Color accentColor;

  const AnimatedDiceWidget({
    super.key,
    required this.isRolling,
    required this.finalValue,
    required this.accentColor,
    this.onRoll,
    this.canRoll = false,
  });

  @override
  State<AnimatedDiceWidget> createState() => _AnimatedDiceWidgetState();
}

class _AnimatedDiceWidgetState extends State<AnimatedDiceWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    if (widget.isRolling) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(AnimatedDiceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _ctrl.forward(from: 0);
      _ctrl.repeat();
    } else if (!widget.isRolling && oldWidget.isRolling) {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.canRoll ? widget.onRoll : null,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;
          final double scale = widget.isRolling
              ? 1.0 + 0.38 * math.sin(t * math.pi)
              : 1.0;

          return Transform.scale(
            scale: scale,
            child: SizedBox(
              width: 44,
              height: 44,
              child: widget.isRolling
                  ? CustomPaint(
                      painter: _Cube3DPainter(
                        rx: t * math.pi * 4.0 + 0.5,
                        ry: t * math.pi * 6.0 + 0.4,
                        rz: t * math.pi * 2.0,
                      ),
                    )
                  : CustomPaint(
                      painter: _FlatDiceFacePainter(widget.finalValue.clamp(1, 6)),
                    ),
            ),
          );
        },
      ),
    );
  }
}

/// Settled 2D/3D-shaded white rounded dice face inside the tray.
class _FlatDiceFacePainter extends CustomPainter {
  final int value;
  _FlatDiceFacePainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final rect = Rect.fromLTWH(0, 0, w, w);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(9));

    canvas.drawRRect(rrect.shift(const Offset(1, 2)), Paint()..color = Colors.black38);
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFD6D6D6)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.grey.shade500
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    _drawPipsOnRect(canvas, rect, value);
  }

  @override
  bool shouldRepaint(covariant _FlatDiceFacePainter old) => old.value != value;
}

void _drawPipsOnRect(Canvas canvas, Rect rect, int value) {
  final w = rect.width;
  final r = value == 1 ? w * 0.145 : w * 0.095;
  final l = rect.left + w * 0.26;
  final c = rect.left + w * 0.5;
  final h = rect.left + w * 0.74;
  final t = rect.top + w * 0.26;
  final m = rect.top + w * 0.5;
  final b = rect.top + w * 0.74;

  final Map<int, List<Offset>> pips = {
    1: [Offset(c, m)],
    2: [Offset(l, t), Offset(h, b)],
    3: [Offset(l, t), Offset(c, m), Offset(h, b)],
    4: [Offset(l, t), Offset(h, t), Offset(l, b), Offset(h, b)],
    5: [Offset(l, t), Offset(h, t), Offset(c, m), Offset(l, b), Offset(h, b)],
    6: [Offset(l, t), Offset(h, t), Offset(l, m), Offset(h, m), Offset(l, b), Offset(h, b)],
  };

  final pipPaint = Paint()..color = const Color(0xFF151515);
  for (final p in pips[value] ?? [Offset(c, m)]) {
    canvas.drawCircle(p, r, pipPaint);
  }
}

/// True 3D projected cube with 6 numbered faces & perspective shading.
class _Cube3DPainter extends CustomPainter {
  final double rx, ry, rz;
  _Cube3DPainter({required this.rx, required this.ry, required this.rz});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final half = size.width * 0.42;

    // 8 vertices of cube
    final verts = [
      [-1.0, -1.0, -1.0],
      [1.0, -1.0, -1.0],
      [1.0, 1.0, -1.0],
      [-1.0, 1.0, -1.0],
      [-1.0, -1.0, 1.0],
      [1.0, -1.0, 1.0],
      [1.0, 1.0, 1.0],
      [-1.0, 1.0, 1.0],
    ].map((v) => _rotate(v[0] * half, v[1] * half, v[2] * half)).toList();

    // 6 faces: [v0, v1, v2, v3, diceValue]
    final faces = [
      [4, 5, 6, 7, 1], // front
      [1, 0, 3, 2, 6], // back
      [5, 1, 2, 6, 3], // right
      [0, 4, 7, 3, 4], // left
      [0, 1, 5, 4, 2], // top
      [7, 6, 2, 3, 5], // bottom
    ];

    // Compute average z and back-face culling
    final visible = <_Face3D>[];
    for (final f in faces) {
      final p0 = verts[f[0]];
      final p1 = verts[f[1]];
      final p2 = verts[f[2]];
      final p3 = verts[f[3]];
      // Cross product z in screen space
      final ax = p1[0] - p0[0], ay = p1[1] - p0[1];
      final bx = p2[0] - p0[0], by = p2[1] - p0[1];
      final crossZ = ax * by - ay * bx;
      if (crossZ > 0) {
        final avgZ = (p0[2] + p1[2] + p2[2] + p3[2]) / 4.0;
        visible.add(_Face3D([p0, p1, p2, p3], f[4], avgZ));
      }
    }

    visible.sort((a, b) => a.z.compareTo(b.z));

    for (final face in visible) {
      final pts = face.pts.map((p) {
        final persp = 260.0 / (260.0 - p[2]);
        return Offset(cx + p[0] * persp, cy + p[1] * persp);
      }).toList();

      final path = Path()
        ..moveTo(pts[0].dx, pts[0].dy)
        ..lineTo(pts[1].dx, pts[1].dy)
        ..lineTo(pts[2].dx, pts[2].dy)
        ..lineTo(pts[3].dx, pts[3].dy)
        ..close();

      // Lighting based on face z
      final shade = ((face.z / half + 1) * 0.5).clamp(0.0, 1.0);
      final gray = (205 + shade * 50).round().clamp(190, 255);
      canvas.drawPath(path, Paint()..color = Color.fromARGB(255, gray, gray, gray));
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.grey.shade600
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );

      // Draw pips using bilinear interpolation on the 3D quad
      _drawQuadPips(canvas, pts, face.value);
    }
  }

  void _drawQuadPips(Canvas canvas, List<Offset> q, int value) {
    Offset interp(double u, double v) {
      final top = Offset.lerp(q[0], q[1], u)!;
      final bot = Offset.lerp(q[3], q[2], u)!;
      return Offset.lerp(top, bot, v)!;
    }

    final Map<int, List<List<double>>> coords = {
      1: [[0.5, 0.5]],
      2: [[0.28, 0.28], [0.72, 0.72]],
      3: [[0.28, 0.28], [0.5, 0.5], [0.72, 0.72]],
      4: [[0.28, 0.28], [0.72, 0.28], [0.28, 0.72], [0.72, 0.72]],
      5: [[0.28, 0.28], [0.72, 0.28], [0.5, 0.5], [0.28, 0.72], [0.72, 0.72]],
      6: [[0.28, 0.25], [0.72, 0.25], [0.28, 0.5], [0.72, 0.5], [0.28, 0.75], [0.72, 0.75]],
    };

    final r = value == 1 ? 3.8 : 2.5;
    final paint = Paint()..color = const Color(0xFF151515);
    for (final uv in coords[value] ?? [[0.5, 0.5]]) {
      canvas.drawCircle(interp(uv[0], uv[1]), r, paint);
    }
  }

  List<double> _rotate(double x, double y, double z) {
    // Rotate X
    final cy = math.cos(rx), sy = math.sin(rx);
    final y1 = y * cy - z * sy;
    final z1 = y * sy + z * cy;
    // Rotate Y
    final cx = math.cos(ry), sx = math.sin(ry);
    final x2 = x * cx + z1 * sx;
    final z2 = -x * sx + z1 * cx;
    // Rotate Z
    final cz = math.cos(rz), sz = math.sin(rz);
    final x3 = x2 * cz - y1 * sz;
    final y3 = x2 * sz + y1 * cz;
    return [x3, y3, z2];
  }

  @override
  bool shouldRepaint(covariant _Cube3DPainter old) => true;
}

class _Face3D {
  final List<List<double>> pts;
  final int value;
  final double z;
  _Face3D(this.pts, this.value, this.z);
}
