import 'package:flutter/material.dart';

import '../theme.dart';

class CollectionCover extends StatelessWidget {
  const CollectionCover({
    super.key,
    required this.plants,
    required this.categories,
  });

  final int plants, categories;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return LayoutBuilder(builder: (context, box) {
      final artWidth = scale > 1.55 || box.maxWidth < 245
          ? 0.0
          : box.maxWidth < 330
              ? 81.0
              : box.maxWidth < 470
                  ? 102.0
                  : 132.0;
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF07382C), Color(0xFF135741)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 14, 18),
          child: Row(children: [
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('KOLEKSI PRIBADI',
                    style: TextStyle(
                        color: sprout,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.55)),
                const SizedBox(height: 8),
                Text('Kebun saya',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: canopyText,
                        fontSize: 32,
                        height: 1.06,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text('$plants tanaman  ·  $categories kategori pribadi',
                    style: const TextStyle(
                        color: canopyMuted, fontSize: 13, height: 1.4)),
              ],
            )),
            if (artWidth > 0) ...[
              const SizedBox(width: 7),
              ExcludeSemantics(
                  child: SizedBox(
                width: artWidth,
                height: artWidth * .96,
                child: const CustomPaint(painter: _PotIllustration()),
              )),
            ],
          ]),
        ),
      );
    });
  }
}

/// Small vector illustration: a terracotta pot, three leaves and their veins.
class _PotIllustration extends CustomPainter {
  const _PotIllustration();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 118, size.height / 114);
    final fill = Paint()..isAntiAlias = true;
    final pen = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const light = Color(0xFFCBE4A6);
    canvas.drawCircle(
        const Offset(64, 55), 47, fill..color = const Color(0xFF24634C));
    canvas.drawCircle(
        const Offset(64, 55),
        52,
        pen
          ..strokeWidth = .8
          ..color = const Color(0xFF4E8066));
    canvas.drawOval(const Rect.fromLTWH(27, 100, 69, 5),
        fill..color = const Color(0xFF154B39));
    canvas.drawPath(
        Path()
          ..moveTo(59, 74)
          ..quadraticBezierTo(57, 51, 69, 21),
        pen
          ..strokeWidth = 2.4
          ..color = light);
    canvas.drawPath(
        Path()
          ..moveTo(59, 73)
          ..quadraticBezierTo(49, 46, 27, 36),
        pen..strokeWidth = 1.8);
    canvas.drawPath(
        Path()
          ..moveTo(59, 75)
          ..quadraticBezierTo(70, 57, 91, 49),
        pen);
    void blade(
        Offset root, Offset tip, Offset side1, Offset side2, Color color) {
      canvas.drawPath(
          Path()
            ..moveTo(root.dx, root.dy)
            ..quadraticBezierTo(side1.dx, side1.dy, tip.dx, tip.dy)
            ..quadraticBezierTo(side2.dx, side2.dy, root.dx, root.dy)
            ..close(),
          fill..color = color);
      canvas.drawLine(
          root,
          Offset.lerp(root, tip, .89)!,
          pen
            ..strokeWidth = 1
            ..color = const Color(0xFF366B47));
    }

    blade(const Offset(59, 54), const Offset(76, 9), const Offset(49, 29),
        const Offset(82, 40), sprout);
    blade(const Offset(53, 59), const Offset(20, 31), const Offset(46, 30),
        const Offset(25, 57), const Color(0xFF8ED389));
    blade(const Offset(65, 65), const Offset(99, 42), const Offset(74, 42),
        const Offset(88, 65), const Color(0xFFB9E69F));
    canvas.drawPath(
        Path()
          ..moveTo(41, 73)
          ..lineTo(82, 73)
          ..lineTo(76, 98)
          ..quadraticBezierTo(75, 101, 72, 101)
          ..lineTo(51, 101)
          ..quadraticBezierTo(48, 101, 47, 98)
          ..close(),
        fill..color = const Color(0xFFE8A379));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(38, 70, 47, 8), const Radius.circular(3)),
        fill..color = const Color(0xFFF4C59B));
    canvas.drawLine(
        const Offset(52, 82),
        const Offset(55, 95),
        pen
          ..color = const Color(0xFFB97957)
          ..strokeWidth = 1.2);
    canvas.drawCircle(const Offset(21, 73), 1.7, fill..color = sunlight);
    canvas.drawCircle(const Offset(96, 25), 1.3, fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PotIllustration oldDelegate) => false;
}
