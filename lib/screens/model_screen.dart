import 'dart:async';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../widgets/design.dart';
import '../widgets/native_demo_viewer.dart';

class ModelScreen extends StatelessWidget {
  const ModelScreen({
    super.key,
    required this.plantName,
    required this.asset,
    required this.demo,
  });
  final String plantName, asset;
  final bool demo;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('3D Exploration')),
    body: SafeArea(
      child: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            ModelPanel(
              plantName: plantName,
              asset: asset,
              demo: demo,
              fullscreen: true,
            ),
            if (demo) ...[
              const SizedBox(height: 16),
              const Notice(
                'A species-specific model is not available for this plant yet. This generic botanical study is for exploring the 3D controls.',
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class ModelPanel extends StatefulWidget {
  const ModelPanel({
    super.key,
    required this.plantName,
    required this.asset,
    required this.demo,
    this.fullscreen = false,
  });
  final String plantName, asset;
  final bool demo, fullscreen;
  @override
  State<ModelPanel> createState() => _ModelPanelState();
}

class _ModelPanelState extends State<ModelPanel> with WidgetsBindingObserver {
  Future<void> Function(String)? javascript;
  Timer? timeout;
  bool loaded = false, failed = false, autoRotate = false;
  int revision = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.demo) _watchLoading();
  }

  void _watchLoading() {
    timeout?.cancel();
    timeout = Timer(const Duration(seconds: 35), () {
      if (mounted && !loaded) setState(() => failed = true);
    });
  }

  Future<void> _js(String code) async {
    try {
      await javascript?.call(code);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> _zoom(double factor) => _js(
    '''(() => { const m=document.querySelector('model-viewer'); const o=m.getCameraOrbit();
    const base=window.palomaBaseRadius||o.radius; const radius=Math.max(base*0.6, Math.min(base*2, o.radius*$factor));
    m.cameraOrbit=o.theta+'rad '+o.phi+'rad '+radius+'m'; })();''',
  );
  Future<void> _reset() => _js(
    "const m=document.querySelector('model-viewer'); m.cameraOrbit='-25deg 80deg 105%'; m.fieldOfView='auto'; m.jumpCameraToGoal();",
  );
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      unawaited(
        _js("document.querySelector('model-viewer').autoRotate=false;"),
      );
    } else if (autoRotate) {
      unawaited(_js("document.querySelector('model-viewer').autoRotate=true;"));
    }
  }

  @override
  void dispose() {
    timeout?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.demo
      ? NativeDemoViewer(
          asset: widget.asset,
          plantName: widget.plantName,
          fullscreen: widget.fullscreen,
          onFullscreen: widget.fullscreen
              ? null
              : () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ModelScreen(
                      plantName: widget.plantName,
                      asset: widget.asset,
                      demo: true,
                    ),
                  ),
                ),
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.plantName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            PlantBadge(
              widget.demo
                  ? 'Demo model • generic botanical study'
                  : 'Reference model',
              caution: widget.demo,
            ),
            const SizedBox(height: 12),
            const Text('Drag to rotate • Pinch to zoom.'),
            const SizedBox(height: 12),
            SizedBox(
              height: widget.fullscreen
                  ? (MediaQuery.sizeOf(context).height - 320).clamp(
                      240.0,
                      700.0,
                    )
                  : 340,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: failed
                    ? EmptyState(
                        icon: Icons.view_in_ar_outlined,
                        title: 'The model could not load',
                        message:
                            'Retry to reload the asset. A current system WebView with WebGL support is needed.',
                        action: 'Retry',
                        onAction: () {
                          setState(() {
                            loaded = false;
                            failed = false;
                            revision++;
                            javascript = null;
                          });
                          _watchLoading();
                        },
                      )
                    : Stack(
                        children: [
                          ModelViewer(
                            key: ValueKey('${widget.asset}-$revision'),
                            src: widget.asset,
                            alt: widget.demo
                                ? 'Generic botanical demonstration model'
                                : '${widget.plantName} reference model',
                            id: 'paloma-model',
                            backgroundColor: Palette.ivory,
                            cameraControls: true,
                            disablePan: true,
                            disableTap: true,
                            ar: false,
                            autoRotate: false,
                            cameraOrbit: '-25deg 80deg 105%',
                            minCameraOrbit: 'auto 15deg 60%',
                            maxCameraOrbit: 'auto 165deg 200%',
                            loading: Loading.eager,
                            reveal: Reveal.auto,
                            interactionPrompt: InteractionPrompt.none,
                            environmentImage: 'neutral',
                            shadowIntensity: .3,
                            debugLogging: false,
                            onWebViewCreated: (controller) {
                              javascript = controller.runJavaScript;
                            },
                            javascriptChannels: {
                              JavascriptChannel(
                                'PalomaStatus',
                                onMessageReceived: (message) {
                                  if (!mounted) return;
                                  if (message.message == 'loaded') {
                                    timeout?.cancel();
                                    setState(() => loaded = true);
                                  } else if (message.message == 'error') {
                                    timeout?.cancel();
                                    setState(() => failed = true);
                                  }
                                },
                              ),
                            },
                            relatedJs:
                                '''const palomaModel=document.querySelector('model-viewer');
            palomaModel.addEventListener('load',()=>{window.palomaBaseRadius=palomaModel.getCameraOrbit().radius;PalomaStatus.postMessage('loaded');});
            palomaModel.addEventListener('error',()=>PalomaStatus.postMessage('error'));
            window.addEventListener('error',()=>PalomaStatus.postMessage('error'));''',
                          ),
                          if (!loaded)
                            const Positioned.fill(
                              child: IgnorePointer(
                                child: ColoredBox(
                                  color: Palette.ivory,
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircularProgressIndicator(),
                                        SizedBox(height: 12),
                                        Text('Loading model…'),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Zoom out',
                  onPressed: loaded ? () => _zoom(1.18) : null,
                  icon: const Icon(Icons.remove),
                ),
                IconButton(
                  tooltip: 'Zoom in',
                  onPressed: loaded ? () => _zoom(.85) : null,
                  icon: const Icon(Icons.add),
                ),
                IconButton(
                  tooltip: 'Reset View',
                  onPressed: loaded ? _reset : null,
                  icon: const Icon(Icons.refresh),
                ),
                if (!widget.fullscreen)
                  IconButton(
                    tooltip: 'Fullscreen mode',
                    icon: const Icon(Icons.fullscreen),
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ModelScreen(
                          plantName: widget.plantName,
                          asset: widget.asset,
                          demo: widget.demo,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Automatic rotation'),
              value: autoRotate,
              onChanged: loaded
                  ? (value) {
                      setState(() => autoRotate = value);
                      unawaited(
                        _js(
                          "document.querySelector('model-viewer').autoRotate=$value;",
                        ),
                      );
                    }
                  : null,
            ),
            const Text(
              'Bundled reference asset • no reconstruction from your photo.',
              style: TextStyle(fontSize: 12, color: Palette.muted),
            ),
          ],
        );
}
