import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Тюндюк — солнце с 40 лучами и перекрещёнными жердями юрты, как на флаге.
class Tunduk extends StatelessWidget {
  const Tunduk({super.key, this.size = 40, this.color = AppColors.sun, this.lattice = AppColors.red, this.rays = true});

  final double size;
  final Color color;
  final Color lattice;
  final bool rays;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: TundukPainter(color: color, lattice: lattice, rays: rays));
}

class TundukPainter extends CustomPainter {
  const TundukPainter({required this.color, required this.lattice, this.rays = true});

  final Color color;
  final Color lattice;
  final bool rays;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final fill = Paint()..color = color;
    if (rays) {
      // 40 лучей, как на флаге
      final path = Path();
      for (var i = 0; i < 40; i++) {
        final a = i * math.pi * 2 / 40;
        final w = math.pi / 40 * 0.55;
        path
          ..moveTo(c.dx + math.cos(a - w) * r * 0.58, c.dy + math.sin(a - w) * r * 0.58)
          ..lineTo(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r)
          ..lineTo(c.dx + math.cos(a + w) * r * 0.58, c.dy + math.sin(a + w) * r * 0.58)
          ..close();
      }
      canvas.drawPath(path, fill);
    }
    final disk = rays ? r * 0.6 : r;
    canvas.drawCircle(c, disk, fill);

    // венец тюндюка и по три перекрещённые жерди в каждую сторону
    final stroke = Paint()
      ..color = lattice
      ..style = PaintingStyle.stroke
      ..strokeWidth = disk * 0.09
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, disk * 0.82, stroke);
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: disk * 0.82)));
    for (final dir in [-1.0, 1.0]) {
      for (final k in [-0.42, 0.0, 0.42]) {
        final path = Path()
          ..moveTo(c.dx + dir * disk * 0.9, c.dy + disk * (k - 0.9))
          ..quadraticBezierTo(c.dx + dir * disk * 0.05, c.dy + disk * k, c.dx - dir * disk * 0.9, c.dy + disk * (k + 0.9));
        canvas.drawPath(path, stroke);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(TundukPainter old) => old.color != color || old.lattice != lattice || old.rays != rays;
}

/// Силуэт гор (Ала-Тоо) для низа заголовков.
class MountainsPainter extends CustomPainter {
  const MountainsPainter({required this.color, this.snow});

  final Color color;
  final Color? snow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final back = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.62)
      ..lineTo(w * 0.12, h * 0.3)
      ..lineTo(w * 0.22, h * 0.55)
      ..lineTo(w * 0.38, h * 0.08)
      ..lineTo(w * 0.52, h * 0.5)
      ..lineTo(w * 0.63, h * 0.28)
      ..lineTo(w * 0.78, h * 0.6)
      ..lineTo(w * 0.9, h * 0.22)
      ..lineTo(w, h * 0.45)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(back, Paint()..color = color);
    final s = snow;
    if (s != null) {
      final cap = Path()
        ..moveTo(w * 0.38, h * 0.08)
        ..lineTo(w * 0.415, h * 0.21)
        ..lineTo(w * 0.395, h * 0.19)
        ..lineTo(w * 0.38, h * 0.25)
        ..lineTo(w * 0.36, h * 0.18)
        ..lineTo(w * 0.343, h * 0.2)
        ..close();
      canvas.drawPath(cap, Paint()..color = s);
    }
  }

  @override
  bool shouldRepaint(MountainsPainter old) => old.color != color || old.snow != snow;
}
