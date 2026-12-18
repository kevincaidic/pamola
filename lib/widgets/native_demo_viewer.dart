import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../services/demo_mesh.dart';
import 'design.dart';

/// Interactive projection of the actual bundled geometry using Flutter Canvas.
class NativeDemoViewer extends StatefulWidget {
  const NativeDemoViewer({
    super.key,
    required this.asset,
    required this.plantName,
    this.fullscreen = false,
    this.onFullscreen,
    this.embedded = false,
    this.viewportHeight,
  });
  final String asset, plantName;
  final bool fullscreen;
  final bool embedded;
  final double? viewportHeight;
  final VoidCallback? onFullscreen;
  @override
  State<NativeDemoViewer> createState() => _NativeDemoViewerState();
}

class _NativeDemoViewerState extends State<NativeDemoViewer>
    with SingleTickerProviderStateMixin {
  late Future<DemoMesh> mesh;
  late final AnimationController rotation;
  double yaw = -.44, pitch = .12, zoom = 1, gestureZoom = 1;
  bool automatic = false;

  @override
  void initState() {
    super.initState();
    mesh = DemoMesh.load(widget.asset);
    rotation = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 25),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && automatic) _stopRotation();
  }

  double get currentYaw => yaw + rotation.value * math.pi * 2;
  void _stopRotation() {
    yaw = currentYaw;
    rotation.stop();
    rotation.value = 0;
    automatic = false;
  }

  @override
  void dispose() {
    rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<DemoMesh>(
    future: mesh,
    builder: (context, snapshot) {
      final ready = snapshot.hasData;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.embedded) ...[
            Text(
              widget.plantName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const PlantBadge(
              'Demo model • generic botanical study',
              caution: true,
            ),
            const SizedBox(height: 12),
            const Text('Drag to rotate • Pinch to zoom.'),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height:
                widget.viewportHeight ??
                (widget.fullscreen
                    ? (MediaQuery.sizeOf(context).height - 320).clamp(
                        240.0,
                        700.0,
                      )
                    : 340),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Palette.sage,
                  gradient: widget.embedded
                      ? const RadialGradient(
                          radius: .9,
                          colors: [Palette.sage, Palette.ivory],
                        )
                      : null,
                ),
                child: snapshot.hasError
                    ? EmptyState(
                        title: 'The model could not load',
                        message: 'The bundled demo asset could not be opened.',
                        action: 'Retry',
                        onAction: () => setState(
                          () =>
                              mesh = DemoMesh.load(widget.asset, reload: true),
                        ),
                      )
                    : !ready
                    ? const Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: 'Loading model',
                        ),
                      )
                    : Semantics(
                        label: 'Interactive generic botanical 3D model',
                        child: GestureDetector(
                          onScaleStart: (_) => setState(() {
                            _stopRotation();
                            gestureZoom = zoom;
                          }),
                          onScaleUpdate: (details) => setState(() {
                            yaw += details.focalPointDelta.dx * .012;
                            pitch = (pitch + details.focalPointDelta.dy * .009)
                                .clamp(-1.1, 1.1);
                            zoom = (gestureZoom * details.scale).clamp(.6, 2.0);
                          }),
                          child: RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: rotation,
                              builder: (_, _) => CustomPaint(
                                key: const ValueKey('native-demo-model'),
                                painter: DemoMeshPainter(
                                  snapshot.requireData,
                                  currentYaw,
                                  pitch,
                                  zoom,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          if (!widget.embedded) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                IconButton(
                  tooltip: 'Zoom out',
                  onPressed: ready
                      ? () =>
                            setState(() => zoom = (zoom / 1.18).clamp(.6, 2.0))
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                IconButton(
                  tooltip: 'Zoom in',
                  onPressed: ready
                      ? () =>
                            setState(() => zoom = (zoom * 1.18).clamp(.6, 2.0))
                      : null,
                  icon: const Icon(Icons.add),
                ),
                IconButton(
                  tooltip: 'Reset View',
                  onPressed: ready
                      ? () => setState(() {
                          _stopRotation();
                          yaw = -.44;
                          pitch = .12;
                          zoom = 1;
                        })
                      : null,
                  icon: const Icon(Icons.refresh),
                ),
                if (widget.onFullscreen != null)
                  IconButton(
                    tooltip: 'Fullscreen mode',
                    onPressed: widget.onFullscreen,
                    icon: const Icon(Icons.fullscreen),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Automatic rotation'),
              value: automatic,
              onChanged: ready && !MediaQuery.disableAnimationsOf(context)
                  ? (value) => setState(() {
                      if (value) {
                        automatic = true;
                        rotation.repeat();
                      } else {
                        _stopRotation();
                      }
                    })
                  : null,
            ),
            const Text(
              'Bundled generic demo • not a species-identification reference.',
              style: TextStyle(fontSize: 12, color: Palette.muted),
            ),
          ],
        ],
      );
    },
  );
}

class DemoMeshPainter extends CustomPainter {
  DemoMeshPainter(this.mesh, this.yaw, this.pitch, this.zoom);
  final DemoMesh mesh;
  final double yaw, pitch, zoom;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = math.cos(yaw),
        sy = math.sin(yaw),
        cp = math.cos(pitch),
        sp = math.sin(pitch);
    final scale = math.min(size.width / 2.6, size.height / 3.1) * zoom;
    final projected = <({double depth, List<Offset> points, int color})>[];
    for (final triangle in mesh.triangles) {
      final points = <Offset>[];
      double depth = 0;
      for (var i = 0; i < 9; i += 3) {
        final x = triangle.positions[i],
            y = triangle.positions[i + 1] - .15,
            z = triangle.positions[i + 2];
        final rx = x * cy + z * sy, rz = -x * sy + z * cy;
        final ry = y * cp - rz * sp, zz = y * sp + rz * cp;
        final perspective = 5 / (5 - zz);
        points.add(
          Offset(
            size.width / 2 + rx * scale * perspective,
            size.height / 2 - ry * scale * perspective,
          ),
        );
        depth += zz;
      }
      final n = triangle.normal;
      final nx = n[0] * cy + n[2] * sy, nz = -n[0] * sy + n[2] * cy;
      final ny = n[1] * cp - nz * sp, normalZ = n[1] * sp + nz * cp;
      final light = .6 + .4 * math.max(0, nx * -.3 + ny * .7 + normalZ * .64);
      final rgb = triangle.color
          .map((v) => (v * light * 255).round().clamp(0, 255))
          .toList();
      projected.add((
        depth: depth,
        points: points,
        color: 0xff000000 | rgb[0] << 16 | rgb[1] << 8 | rgb[2],
      ));
    }
    projected.sort((a, b) => a.depth.compareTo(b.depth));
    final positions = Float32List(projected.length * 6),
        colors = Int32List(projected.length * 3);
    for (var i = 0; i < projected.length; i++) {
      for (var j = 0; j < 3; j++) {
        positions[i * 6 + j * 2] = projected[i].points[j].dx;
        positions[i * 6 + j * 2 + 1] = projected[i].points[j].dy;
        colors[i * 3 + j] = projected[i].color;
      }
    }
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      positions,
      colors: colors,
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }

  @override
  bool shouldRepaint(DemoMeshPainter oldDelegate) =>
      mesh != oldDelegate.mesh ||
      yaw != oldDelegate.yaw ||
      pitch != oldDelegate.pitch ||
      zoom != oldDelegate.zoom;
}
