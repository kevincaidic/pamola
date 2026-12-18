import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../widgets/design.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.app, this.onGetStarted});

  final AppState app;
  final VoidCallback? onGetStarted;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Palette.ivory,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Palette.ivory,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: Palette.ivory,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final artHeight = (viewport.maxHeight * .57 - (textScale - 1) * 220)
                .clamp(180.0, 470.0);
            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: viewport.maxWidth.clamp(0.0, 440.0),
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: viewport.maxHeight),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        (viewport.maxHeight * .045).clamp(20.0, 38.0),
                        24,
                        24,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const _WelcomeBrand(),
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 32),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: artHeight,
                                  width: double.infinity,
                                  child: Image.asset(
                                    'assets/branding/pamola-logo.png',
                                    fit: BoxFit.contain,
                                    semanticLabel: 'Pamola logo',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Discover herbal plants.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 30,
                                    height: 1.2,
                                    letterSpacing: -1,
                                    fontWeight: FontWeight.w700,
                                    color: Palette.forest,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Explore herbal plants and sample guides. No account needed.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: Palette.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: double.infinity,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(32),
                                gradient: const LinearGradient(
                                  colors: [Palette.green, Palette.forest],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Palette.forest.withValues(
                                      alpha: .15,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: FilledButton(
                                onPressed: onGetStarted ?? () => app.welcome(),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shadowColor: Colors.transparent,
                                  minimumSize: const Size(48, 50),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 14,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Get Started',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Icon(Icons.arrow_forward_rounded, size: 19),
                                  ],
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
        ),
      ),
    ),
  );
}

class _WelcomeBrand extends StatelessWidget {
  const _WelcomeBrand();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'PAMOLA',
    excludeSemantics: true,
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: Size(26, 26), painter: _LeafMark()),
        SizedBox(width: 8),
        Text(
          'PAMOLA',
          style: TextStyle(
            fontSize: 16,
            letterSpacing: 3.5,
            fontWeight: FontWeight.w500,
            color: Palette.forest,
          ),
        ),
      ],
    ),
  );
}

class _LeafMark extends CustomPainter {
  const _LeafMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 26, size.height / 26);
    final left = Path()
      ..moveTo(11.8, 24)
      ..cubicTo(2, 20, 1.5, 12, 4, 8)
      ..cubicTo(11, 9, 14, 15, 11.8, 24);
    final right = Path()
      ..moveTo(13, 24)
      ..cubicTo(11, 12, 16, 5, 25, 2)
      ..cubicTo(26, 12, 22, 19, 13, 24);
    canvas.drawPath(left, Paint()..color = Palette.forest);
    canvas.drawPath(right, Paint()..color = Palette.green);
    canvas.drawPath(
      Path()
        ..moveTo(12.4, 25)
        ..quadraticBezierTo(14.5, 13, 20.5, 7),
      Paint()
        ..color = Palette.ivory
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(_LeafMark oldDelegate) => false;
}
