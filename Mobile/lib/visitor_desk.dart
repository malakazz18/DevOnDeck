
import 'dart:math' as math;
import 'package:flutter/material.dart';

class VisitorDesk extends StatefulWidget {
  const VisitorDesk({super.key});

  @override
  State<VisitorDesk> createState() => _VisitorDeskState();
}

class _VisitorDeskState extends State<VisitorDesk>
    with SingleTickerProviderStateMixin {
  late AnimationController animation;
  bool night = false;
  bool hovering = false;

  @override
  void initState() {
    super.initState();
    animation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final deskWidth = math.min(constraints.maxWidth, 850.0);
        final scale = deskWidth / 540;

        return Center(
          child: SizedBox(
            width: deskWidth,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: AspectRatio(
                aspectRatio: 540 / 404,
                child: MouseRegion(
                  onEnter: (_) => setState(() => hovering = true),
                  onExit: (_) => setState(() => hovering = false),
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: animation,
                          builder: (context, child) {
                            return CustomPaint(
                              painter: _DeskPainter(
                                progress: animation.value,
                                night: night,
                                hovering: hovering,
                              ),
                            );
                          },
                        ),
                      ),
                      Positioned(
                        right: 12 * scale,
                        top: 12 * scale,
                        child: Material(
                          color: const Color(0xdffffdf7),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              setState(() => night = !night);
                            },
                            child: SizedBox(
                              width: 38 * scale,
                              height: 38 * scale,
                              child: Icon(
                                night
                                    ? Icons.wb_sunny_outlined
                                    : Icons.nightlight_outlined,
                                color: const Color(0xff432f2e),
                                size: 19 * scale,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DeskPainter extends CustomPainter {
  final double progress;
  final bool night;
  final bool hovering;

  _DeskPainter({
    required this.progress,
    required this.night,
    required this.hovering,
  });

  static const ink = Color(0xff432f2e);
  static const butter = Color(0xfffeefb8);
  static const blue = Color(0xffc4dae8);
  static const cream = Color(0xfffffcf7);
  static const wood = Color(0xffd9bb9c);
  static const woodDark = Color(0xffdbb992);

  late Canvas c;

  double get wave => math.sin(progress * math.pi * 2);

  Paint paintColor(
    Color color, {
    PaintingStyle style = PaintingStyle.fill,
    double stroke = 2,
  }) {
    return Paint()
      ..color = color
      ..style = style
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
  }

  void path(
    List<Offset> points,
    Color color, {
    bool close = false,
    double stroke = 2,
  }) {
    final value = Path()
      ..moveTo(points.first.dx, points.first.dy);

    for (final point in points.skip(1)) {
      value.lineTo(point.dx, point.dy);
    }

    if (close) value.close();

    c.drawPath(
      value,
      paintColor(
        color,
        style: close ? PaintingStyle.fill : PaintingStyle.stroke,
        stroke: stroke,
      ),
    );
  }

  void drawText(
    String text,
    double x,
    double y,
    double size,
    Color color, {
    bool bold = false,
    String family = 'Georgia',
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: size,
          color: color,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      c,
      Offset(
        x - painter.width / 2,
        y - painter.height / 2,
      ),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    c.scale(size.width / 540, size.height / 404);

    final sky = night ? const Color(0xff29374c) : blue;
    final foreground = night ? cream : ink;

    c.drawRect(
      const Rect.fromLTWH(0, 0, 540, 404),
      paintColor(sky),
    );

    final gridPaint = paintColor(
      Colors.white.withOpacity(night ? 0.035 : 0.18),
      style: PaintingStyle.stroke,
      stroke: 0.7,
    );

    for (int x = 0; x <= 540; x += 30) {
      c.drawLine(
        Offset(x.toDouble(), 0),
        Offset(x.toDouble(), 404),
        gridPaint,
      );
    }

    for (int y = 0; y <= 404; y += 30) {
      c.drawLine(
        Offset(0, y.toDouble()),
        Offset(540, y.toDouble()),
        gridPaint,
      );
    }

    c.drawCircle(
      const Offset(277, 201),
      169,
      paintColor(butter),
    );

    c.drawCircle(
      Offset(night ? 207 : 267, night ? 154 : 114),
      154,
      paintColor(sky),
    );

    final stars = [
      [89.0, 170.0, 1.2],
      [361.0, 45.0, 0.74],
      [475.0, 177.0, 1.12],
      [451.0, 206.0, 0.47],
      [91.0, 365.0, 0.7],
    ];

    for (final star in stars) {
      _drawStar(
        Offset(star[0], star[1]),
        star[2],
        night ? butter : cream,
      );
    }

    path(
      const [Offset(153, 67), Offset(140, 50)],
      foreground,
      stroke: 2.5,
    );

    path(
      const [Offset(141, 79), Offset(121, 74)],
      foreground,
      stroke: 2.5,
    );

    path(
      const [Offset(167, 65), Offset(164, 52)],
      foreground,
      stroke: 2.5,
    );

    c.drawOval(
      Rect.fromCenter(
        center: const Offset(272, 339),
        width: 434,
        height: 56,
      ),
      paintColor(ink.withOpacity(0.16)),
    );

    final cable = Path()
      ..moveTo(378, 254)
      ..cubicTo(429, 267, 382, 300, 426, 310)
      ..cubicTo(535, 334, 492, 255, 455, 281)
      ..cubicTo(428, 300, 512, 351, 404, 351);

    c.drawPath(
      cable,
      paintColor(ink, style: PaintingStyle.stroke, stroke: 5),
    );

    c.drawPath(
      cable,
      paintColor(cream, style: PaintingStyle.stroke, stroke: 1.8),
    );

    final casePath = Path()
      ..moveTo(185, 266)
      ..lineTo(185, 303)
      ..lineTo(316, 311)
      ..lineTo(372, 296)
      ..lineTo(372, 256)
      ..close();

    c.drawPath(casePath, paintColor(ink));

    path(
      const [
        Offset(175, 262),
        Offset(329, 271),
        Offset(329, 302),
        Offset(175, 294),
      ],
      woodDark,
      close: true,
    );

    final back = Path()
      ..moveTo(168, 84)
      ..lineTo(248, 70)
      ..lineTo(381, 84)
      ..quadraticBezierTo(396, 86, 397, 103)
      ..lineTo(395, 264)
      ..quadraticBezierTo(394, 275, 385, 278)
      ..lineTo(330, 294)
      ..lineTo(312, 118)
      ..close();

    c.drawPath(back, paintColor(woodDark));

    path(
      const [
        Offset(173, 85),
        Offset(253, 72),
        Offset(384, 86),
        Offset(320, 100),
      ],
      cream,
      close: true,
    );

    path(
      const [Offset(344, 108), Offset(390, 98)],
      ink,
      stroke: 1.8,
    );

    path(
      const [Offset(348, 275), Offset(387, 265)],
      ink,
      stroke: 1.8,
    );

    for (int i = 0; i < 7; i++) {
      path(
        [
          Offset(352 + i * 5.4, 126 - i.toDouble()),
          Offset(352 + i * 5.4, 158 - i.toDouble()),
        ],
        ink,
        stroke: 3.4,
      );
    }

    final monitor = Path()
      ..moveTo(166, 105)
      ..quadraticBezierTo(166, 88, 184, 89)
      ..lineTo(316, 101)
      ..quadraticBezierTo(330, 103, 330, 119)
      ..lineTo(328, 266)
      ..quadraticBezierTo(328, 282, 312, 281)
      ..lineTo(181, 273)
      ..quadraticBezierTo(165, 272, 165, 257)
      ..close();

    c.drawPath(
      monitor,
      paintColor(const Color(0xfffff2d5)),
    );

    path(
      const [
        Offset(174, 264),
        Offset(312, 273),
        Offset(320, 264),
        Offset(322, 117),
      ],
      woodDark,
      stroke: 4,
    );

    c.save();
    c.translate(181, 109);

    final outerScreen = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 132, 137),
      const Radius.circular(24),
    );

    c.drawRRect(outerScreen, paintColor(wood));

    final innerScreen = RRect.fromRectAndRadius(
      const Rect.fromLTWH(7, 7, 118, 123),
      const Radius.circular(21),
    );

    c.drawRRect(innerScreen, paintColor(ink));

    final reflection = Path()
      ..moveTo(23, 17)
      ..lineTo(47, 17);

    c.drawPath(
      reflection,
      paintColor(
        cream.withOpacity(0.45),
        style: PaintingStyle.stroke,
        stroke: 2,
      ),
    );

    drawText('DevOnDeck', 66, 61, 19, butter);

    if (progress < 0.55) {
      path(
        const [Offset(57, 83), Offset(75, 83)],
        blue,
        stroke: 3,
      );
    }

    c.restore();

    path(
      const [
        Offset(123, 343),
        Offset(139, 312),
        Offset(331, 324),
        Offset(331, 338),
        Offset(312, 365),
        Offset(123, 354),
      ],
      wood,
      close: true,
    );

    path(
      const [
        Offset(123, 343),
        Offset(142, 311),
        Offset(331, 324),
        Offset(293, 354),
      ],
      const Color(0xfffff2d5),
      close: true,
    );

    for (int row = 0; row < 2; row++) {
      for (int i = 0; i < 9; i++) {
        final x = 151 + i * 18 - row * 5;
        final y = 314 + row * 9 + i * 1.2;

        final key = Path()
          ..moveTo(x.toDouble(), y)
          ..lineTo(x + 14, y + 1)
          ..lineTo(x + 12, y + 7)
          ..lineTo(x - 2, y + 6)
          ..close();

        c.drawPath(key, paintColor(cream));

        c.drawPath(
          key,
          paintColor(
            ink.withOpacity(0.35),
            style: PaintingStyle.stroke,
            stroke: 0.7,
          ),
        );
      }
    }

    path(
      const [
        Offset(142, 333),
        Offset(171, 335),
        Offset(167, 341),
        Offset(138, 339),
      ],
      cream,
      close: true,
      stroke: 1,
    );

    path(
      const [
        Offset(178, 335),
        Offset(265, 341),
        Offset(261, 347),
        Offset(174, 341),
      ],
      cream,
      close: true,
      stroke: 1,
    );

    final mouse = Path()
      ..moveTo(362, 344)
      ..quadraticBezierTo(362, 320, 387, 320)
      ..quadraticBezierTo(415, 320, 415, 344)
      ..lineTo(411, 354)
      ..lineTo(368, 356)
      ..close();

    c.drawPath(
      mouse,
      paintColor(const Color(0xfffff2d5)),
    );

    path(
      const [Offset(363, 345), Offset(415, 344)],
      ink,
      stroke: 2,
    );

    path(
      const [Offset(384, 322), Offset(381, 333)],
      ink,
      stroke: 2,
    );

    path(
      const [Offset(370, 334), Offset(402, 333)],
      ink,
      stroke: 2,
    );

    final cup = Path()
      ..moveTo(71, 268)
      ..quadraticBezierTo(99, 256, 141, 267)
      ..lineTo(133, 327)
      ..quadraticBezierTo(113, 341, 80, 327)
      ..close();

    c.drawPath(cup, paintColor(butter));

    final handle = Path()
      ..moveTo(80, 278)
      ..cubicTo(34, 257, 33, 325, 87, 310)
      ..lineTo(86, 298)
      ..cubicTo(52, 307, 51, 279, 80, 291);

    c.drawPath(
      handle,
      paintColor(const Color(0xfffff2d5), stroke: 5),
    );

    c.drawOval(
      Rect.fromCenter(
        center: const Offset(106, 268),
        width: 70,
        height: 14,
      ),
      paintColor(const Color(0xfffff2d5)),
    );

    c.drawOval(
      Rect.fromCenter(
        center: const Offset(106, 270),
        width: 52,
        height: 8,
      ),
      paintColor(ink),
    );

    path(
      const [
        Offset(95, 292),
        Offset(87, 299),
        Offset(95, 305),
      ],
      ink,
      stroke: 2.5,
    );

    path(
      const [
        Offset(110, 292),
        Offset(118, 299),
        Offset(110, 305),
      ],
      ink,
      stroke: 2.5,
    );

    path(
      const [Offset(105, 289), Offset(100, 309)],
      ink,
      stroke: 2.5,
    );

    final steamPaint = paintColor(
      night ? butter : ink,
      style: PaintingStyle.stroke,
      stroke: 2.6,
    );

    final steam1 = Path()
      ..moveTo(95, 248 + wave * 2)
      ..cubicTo(81, 236, 111, 230, 95, 217);

    final steam2 = Path()
      ..moveTo(114, 248 + wave * 2)
      ..cubicTo(99, 232, 134, 225, 115, 205);

    c.drawPath(steam1, steamPaint);
    c.drawPath(steam2, steamPaint);

    c.save();
    c.translate(424, 112);
    c.rotate(hovering ? 0.01 : 0.17);
    c.translate(-424, -112);

    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(377, 77, 93, 75),
        const Radius.circular(10),
      ),
      paintColor(ink),
    );

    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(372, 72, 93, 75),
        const Radius.circular(10),
      ),
      paintColor(cream),
    );

    final terminalTop = Path()
      ..moveTo(372, 91)
      ..lineTo(465, 91)
      ..lineTo(465, 82)
      ..quadraticBezierTo(465, 72, 455, 72)
      ..lineTo(382, 72)
      ..quadraticBezierTo(372, 72, 372, 82)
      ..close();

    c.drawPath(terminalTop, paintColor(butter));

    for (int i = 0; i < 3; i++) {
      c.drawCircle(
        Offset(383 + i * 8, 82),
        2.2,
        paintColor(ink),
      );
    }

    path(
      const [
        Offset(403, 107),
        Offset(391, 117),
        Offset(403, 127),
      ],
      ink,
      stroke: 4,
    );

    path(
      const [
        Offset(433, 107),
        Offset(445, 117),
        Offset(433, 127),
      ],
      ink,
      stroke: 4,
    );

    path(
      const [Offset(423, 103), Offset(413, 132)],
      ink,
      stroke: 4,
    );

    c.restore();

    c.save();

    if (hovering) {
      c.translate(-16, -12);
    }

    path(
      const [
        Offset(387, 212),
        Offset(437, 240),
        Offset(415, 244),
        Offset(403, 264),
      ],
      ink,
      close: true,
    );

    path(
      const [
        Offset(384, 207),
        Offset(434, 235),
        Offset(412, 239),
        Offset(400, 259),
      ],
      cream,
      close: true,
    );

    path(
      const [Offset(371, 196), Offset(363, 188)],
      foreground,
      stroke: 2,
    );

    path(
      const [Offset(396, 191), Offset(399, 179)],
      foreground,
      stroke: 2,
    );

    path(
      const [Offset(371, 223), Offset(358, 226)],
      foreground,
      stroke: 2,
    );

    c.restore();
    c.restore();
  }

  void _drawStar(Offset center, double scale, Color color) {
    final points = <Offset>[];

    for (int i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final radius = (i.isEven ? 17.0 : 3.0) * scale;

      points.add(
        Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        ),
      );
    }

    final star = Path()
      ..moveTo(points.first.dx, points.first.dy);

    for (final point in points.skip(1)) {
      star.lineTo(point.dx, point.dy);
    }

    star.close();
    c.drawPath(star, paintColor(color));
  }

  @override
  bool shouldRepaint(covariant _DeskPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.night != night ||
        oldDelegate.hovering != hovering;
  }
}
