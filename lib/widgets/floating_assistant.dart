import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'design.dart';

/// A transparent, touchable character; the entire silhouette opens chat.
class FloatingAssistant extends StatefulWidget {
  const FloatingAssistant({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  State<FloatingAssistant> createState() => _FloatingAssistantState();
}

class _FloatingAssistantState extends State<FloatingAssistant>
    with SingleTickerProviderStateMixin {
  late final AnimationController hover = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      hover.stop();
      hover.value = 0;
    } else if (!hover.isAnimating) {
      hover.repeat();
    }
  }

  @override
  void dispose() {
    hover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Open PAMOLA Assistant',
    child: Tooltip(
      message: 'Chat with PAMOLA',
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          onTap: widget.onPressed,
          excludeFromSemantics: true,
          radius: 42,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: hover,
              builder: (_, _) {
                final lift = (1 - math.cos(hover.value * math.pi * 2)) / 2;
                return SizedBox(
                  width: 88,
                  height: 108,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 21 + lift * 3,
                        right: 21 + lift * 3,
                        bottom: 2,
                        height: 9,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(100),
                            color: Palette.forest.withValues(
                              alpha: .12 - lift * .05,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Palette.forest.withValues(alpha: .1),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8 - lift * 7,
                        left: 0,
                        right: 0,
                        child: const RobotAvatar(),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class RobotAvatar extends StatelessWidget {
  const RobotAvatar({super.key, this.size = 88});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: const CustomPaint(painter: _RobotPainter()),
  );
}

class _RobotPainter extends CustomPainter {
  const _RobotPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final shell = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, Palette.sage, Palette.border],
      ).createShader(const Rect.fromLTWH(15, 17, 73, 78));
    final outline = Paint()
      ..color = Palette.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Leaf antenna.
    canvas.drawLine(
      const Offset(50, 24),
      const Offset(50, 12),
      Paint()
        ..color = Palette.green
        ..strokeWidth = 2.5,
    );
    final leaf = Path()
      ..moveTo(50, 15)
      ..cubicTo(46, 3, 62, 2, 65, 1)
      ..cubicTo(65, 11, 59, 17, 50, 15);
    canvas.drawPath(leaf, Paint()..color = Palette.green);
    canvas.drawLine(
      const Offset(51, 13),
      const Offset(60, 6),
      Paint()
        ..color = Palette.sage
        ..strokeWidth = 1,
    );

    // Separate arms and tapered body keep the robot silhouette visible.
    final body = Path()
      ..moveTo(34, 65)
      ..quadraticBezierTo(26, 81, 36, 92)
      ..quadraticBezierTo(50, 101, 64, 92)
      ..quadraticBezierTo(74, 81, 66, 65)
      ..close();
    canvas.drawShadow(body, Palette.forest.withValues(alpha: .22), 3, true);
    canvas.drawPath(body, shell);
    canvas.drawPath(body, outline);
    for (final arm in [
      const Rect.fromLTWH(17, 70, 12, 20),
      const Rect.fromLTWH(71, 69, 12, 20),
    ]) {
      canvas.drawOval(arm, shell);
      canvas.drawOval(arm, outline);
    }
    canvas.drawOval(
      const Rect.fromLTWH(12, 39, 12, 20),
      Paint()..color = Palette.green,
    );
    canvas.drawOval(
      const Rect.fromLTWH(76, 39, 12, 20),
      Paint()..color = Palette.green,
    );
    final head = RRect.fromRectAndRadius(
      const Rect.fromLTWH(19, 20, 62, 51),
      const Radius.circular(24),
    );
    canvas.drawShadow(
      Path()..addRRect(head),
      Palette.forest.withValues(alpha: .3),
      3,
      true,
    );
    canvas.drawRRect(head, shell);
    canvas.drawRRect(head, outline);
    final visor = RRect.fromRectAndRadius(
      const Rect.fromLTWH(25, 30, 50, 31),
      const Radius.circular(15),
    );
    canvas.drawRRect(
      visor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.ink, Palette.forest],
        ).createShader(visor.outerRect),
    );
    final eyes = Paint()..color = Palette.sage;
    for (final x in [38.0, 62.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, 43), width: 6, height: 9),
          const Radius.circular(3),
        ),
        eyes,
      );
    }
    canvas.drawArc(
      const Rect.fromLTWH(44, 44, 12, 9),
      .15,
      math.pi - .3,
      false,
      Paint()
        ..color = Palette.sage
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      const Rect.fromLTWH(28, 25, 37, 29),
      math.pi * 1.12,
      .75,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: .65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(50, 81), 5, Paint()..color = Palette.green);
    canvas.drawCircle(const Offset(49, 80), 1.5, Paint()..color = Palette.sage);
  }

  @override
  bool shouldRepaint(_RobotPainter oldDelegate) => false;
}
