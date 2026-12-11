import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../theme.dart';

class BotanicalArt extends StatelessWidget {
  const BotanicalArt({
    super.key,
    required this.category,
    this.hero = false,
    this.variant = '',
  });
  final PlantCategory category;
  final bool hero;
  final String variant;

  @override
  Widget build(BuildContext context) {
    final base = hero ? const Color(0xFF9AC487) : category.inkOf(context);
    return ExcludeSemantics(
      child: CustomPaint(
        painter: _BotanicalPainter(category, hero, variant, base),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BotanicalPainter extends CustomPainter {
  const _BotanicalPainter(this.category, this.hero, this.variant, this.base);
  final PlantCategory category;
  final bool hero;
  final String variant;
  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = math.min(size.width, size.height) / 100;
    canvas.save();
    canvas.translate(size.width / 2 - 50 * scale, size.height / 2 - 50 * scale);
    canvas.scale(scale);
    final pale = hero
        ? const Color(0xFFC3DC8F)
        : Color.lerp(base, const Color(0xFFFFFFFF), .24)!;
    final circle = Paint()..color = base.withAlpha(hero ? 36 : 18);
    canvas.drawCircle(const Offset(51, 49), 38, circle);
    final arc = Paint()
      ..color = base.withAlpha(72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .55;
    canvas.drawCircle(const Offset(51, 49), 44, arc);
    for (final o in const [
      Offset(18, 20),
      Offset(81, 24),
      Offset(86, 68),
      Offset(26, 81),
    ]) {
      canvas.drawCircle(o, 1.5, Paint()..color = pale.withAlpha(160));
    }

    if (category == PlantCategory.succulent) {
      for (var i = 0; i < 9; i++) {
        _leaf(
          canvas,
          50,
          52,
          i * 2 * math.pi / 9,
          30,
          8,
          i.isEven ? base : pale,
          base,
        );
      }
      for (var i = 0; i < 5; i++) {
        _leaf(canvas, 50, 52, i * 2 * math.pi / 5 + .32, 17, 5, pale, base);
      }
    } else if (category == PlantCategory.flower) {
      _stem(canvas, 70, 22, base);
      _leaf(canvas, 49, 66, -1.05, 23, 6, pale, base);
      _leaf(canvas, 49, 58, .85, 23, 6, base, pale);
      final petals = variant == 'krisan' ? 11 : 6;
      final petal = variant == 'hibiscus'
          ? const Color(0xFFD86558)
          : const Color(0xFFD29A6B);
      for (var i = 0; i < petals; i++) {
        _leaf(
          canvas,
          52,
          34,
          i * 2 * math.pi / petals,
          20,
          petals > 6 ? 3.8 : 7.0,
          petal,
          base,
        );
      }
      canvas.drawCircle(
        const Offset(52, 34),
        5,
        Paint()..color = const Color(0xFFEBC66E),
      );
    } else if (variant == 'sansevieria') {
      for (final angle in [-.62, -.24, .05, .27, .65]) {
        _leaf(
          canvas,
          50,
          83,
          angle,
          58 - angle.abs() * 25,
          5.5,
          angle < 0 ? pale : base,
          pale,
        );
      }
    } else {
      _stem(canvas, 82, 21, base);
      _leaf(canvas, 48, 73, -1.07, 29, 8, pale, base);
      _leaf(canvas, 51, 65, 1.0, 28, 8, base, pale);
      _leaf(canvas, 49, 53, -1.00, 27, 7, base, pale);
      _leaf(canvas, 52, 45, .88, 26, 8, pale, base);
      _leaf(canvas, 52, 33, .34, 20, 6, base, pale);
      if (variant == 'cabai') {
        final pod = Paint()
          ..color = const Color(0xFFC75139)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(
          Path()
            ..moveTo(59, 59)
            ..quadraticBezierTo(69, 64, 64, 77),
          pod,
        );
      }
    }
    canvas.restore();
  }

  void _stem(Canvas canvas, double bottom, double top, Color color) {
    final ink = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.1;
    canvas.drawPath(
      Path()
        ..moveTo(49, bottom)
        ..quadraticBezierTo(48, 51, 53, top),
      ink,
    );
  }

  void _leaf(
    Canvas canvas,
    double x,
    double y,
    double angle,
    double length,
    double width,
    Color fill,
    Color vein,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..cubicTo(-width * 1.8, -length * .27, -width, -length * .65, 0, -length)
      ..cubicTo(width, -length * .65, width * 1.8, -length * .27, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawLine(
      const Offset(0, -2),
      Offset(0, -length * .79),
      Paint()
        ..strokeWidth = .65
        ..color = vein.withAlpha(135),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BotanicalPainter old) =>
      old.category != category ||
      old.hero != hero ||
      old.variant != variant ||
      old.base != base;
}
