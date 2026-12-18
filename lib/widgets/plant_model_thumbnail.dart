import 'package:flutter/material.dart';
import '../services/demo_mesh.dart';
import 'design.dart';
import 'native_demo_viewer.dart';

/// Real low-detail geometry. The enclosing library row handles taps.
class PlantModelThumbnail extends StatefulWidget {
  const PlantModelThumbnail({
    super.key,
    required this.rotation,
    required this.plantName,
    this.phase = 0,
  });
  final ValueNotifier<double> rotation;
  final String plantName;
  final double phase;
  @override
  State<PlantModelThumbnail> createState() => _PlantModelThumbnailState();
}

class _PlantModelThumbnailState extends State<PlantModelThumbnail> {
  late final Future<DemoMesh> mesh = DemoMesh.load(
    'assets/models/botanical-preview.glb',
  );
  @override
  Widget build(BuildContext context) => Semantics(
    label: '${widget.plantName}, generic 3D demo preview',
    child: IgnorePointer(
      child: SizedBox(
        width: 88,
        height: 92,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                radius: .9,
                colors: [Palette.sage, Palette.ivory],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: FutureBuilder<DemoMesh>(
                    future: mesh,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                          child: Icon(
                            Icons.view_in_ar_outlined,
                            color: Palette.muted,
                            size: 24,
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(
                          child: SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      return RepaintBoundary(
                        child: ValueListenableBuilder<double>(
                          valueListenable: widget.rotation,
                          builder: (_, angle, _) => CustomPaint(
                            key: ValueKey('preview-${widget.plantName}'),
                            painter: DemoMeshPainter(
                              snapshot.requireData,
                              angle + widget.phase,
                              .12,
                              .96,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  left: 5,
                  top: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Palette.green,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      child: Text(
                        '3D',
                        style: TextStyle(
                          fontSize: 8,
                          height: 1.1,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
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
}
