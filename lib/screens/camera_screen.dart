import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../app_state.dart';
import '../widgets/design.dart';

class CameraOutput {
  const CameraOutput({this.image, this.gallery = false});
  final XFile? image;
  final bool gallery;
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, required this.app});
  final AppState app;
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? controller;
  List<CameraDescription> cameras = [];
  int index = 0, generation = 0;
  bool loading = true,
      capturing = false,
      flash = false,
      permanent = false,
      flashSupported = true;
  bool _active = true;
  String? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    final token = ++generation;
    setState(() {
      loading = true;
      error = null;
    });
    final old = controller;
    controller = null;
    await old?.dispose();
    CameraController? next;
    try {
      var permission = await Permission.camera.status;
      if (!permission.isGranted && !permission.isPermanentlyDenied) {
        permission = await Permission.camera.request();
      }
      if (!permission.isGranted) {
        permanent = permission.isPermanentlyDenied || permission.isRestricted;
        throw CameraException(
          'CameraAccessDenied',
          'Camera permission is needed to take a plant photograph. You can also choose a photo from the gallery.',
        );
      }
      cameras = await widget.app.media.cameras();
      if (cameras.isEmpty) {
        throw CameraException(
          'Unavailable',
          'No camera is available on this device. Choose a photograph from your gallery.',
        );
      }
      if (index >= cameras.length) index = 0;
      next = CameraController(
        cameras[index],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await next.initialize();
      try {
        await next.setFlashMode(FlashMode.off);
        flashSupported = true;
      } on CameraException {
        flashSupported = false;
      }
      if (!mounted || token != generation || !_active) {
        await next.dispose();
        return;
      }
      setState(() {
        controller = next;
        loading = false;
        flash = false;
      });
    } catch (e) {
      await next?.dispose();
      if (!mounted || token != generation) return;
      setState(() {
        loading = false;
        error = e is CameraException
            ? e.description ?? 'Could not initialize the camera.'
            : 'Could not start the camera. Retry or choose a photo from the gallery.';
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (controller == null && loading) return;
      _active = false;
      generation++;
      final old = controller;
      controller = null;
      unawaited(old?.dispose() ?? Future<void>.value());
    } else if (state == AppLifecycleState.resumed) {
      _active = true;
      if (controller == null && !loading) {
        unawaited(_initialize());
      }
    }
  }

  Future<void> _capture() async {
    final camera = controller;
    if (camera == null || capturing) return;
    setState(() => capturing = true);
    try {
      final photo = await camera.takePicture();
      if (mounted) Navigator.pop(context, CameraOutput(image: photo));
    } catch (_) {
      if (mounted) {
        setState(() => capturing = false);
        await showMessage(
          context,
          'Could not capture this photo. Please retry or choose an image from the gallery.',
        );
      }
    }
  }

  Future<void> _flash() async {
    try {
      await controller?.setFlashMode(flash ? FlashMode.off : FlashMode.always);
      if (mounted) {
        setState(() => flash = !flash);
      }
    } on CameraException {
      if (mounted) {
        setState(() => flashSupported = false);
        await showMessage(context, 'Flash is unavailable on this camera.');
      }
    }
  }

  @override
  void dispose() {
    generation++;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(controller?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scan Plant')),
        body: SafeArea(
          child: ContentWidth(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                EmptyState(
                  icon: Icons.camera_alt_outlined,
                  title: permanent
                      ? 'Allow camera access'
                      : 'Camera is not ready',
                  message: error!,
                ),
                const SizedBox(height: 20),
                ActionButton(
                  permanent ? 'Open App Settings' : 'Retry Camera',
                  icon: Icons.camera_alt_outlined,
                  onPressed: () {
                    if (permanent) {
                      unawaited(openAppSettings());
                    } else {
                      unawaited(_initialize());
                    }
                  },
                ),
                const SizedBox(height: 12),
                ActionButton(
                  'Choose from Gallery',
                  secondary: true,
                  icon: Icons.photo_library_outlined,
                  onPressed: () =>
                      Navigator.pop(context, const CameraOutput(gallery: true)),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Palette.forest,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (controller != null && controller!.value.isInitialized)
              LayoutBuilder(
                builder: (_, constraints) => ClipRect(
                  child: OverflowBox(
                    maxWidth: constraints.maxWidth,
                    maxHeight: constraints.maxHeight,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: controller!.value.previewSize!.height,
                        height: controller!.value.previewSize!.width,
                        child: CameraPreview(controller!),
                      ),
                    ),
                  ),
                ),
              ),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black54,
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black54,
                    ],
                    stops: [0, .22, .68, 1],
                  ),
                ),
              ),
            ),
            if (loading)
              const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                  semanticsLabel: 'Starting camera',
                ),
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          color: Colors.white,
                          tooltip: 'Back',
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Expanded(
                          child: Text(
                            'Scan Plant',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        IconButton(
                          color: Colors.white,
                          disabledColor: Colors.white38,
                          tooltip: flash ? 'Flash on' : 'Flash off',
                          onPressed: flashSupported && !loading ? _flash : null,
                          icon: Icon(flash ? Icons.flash_on : Icons.flash_off),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text(
                      'Keep the leaves clear and in good light',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          tooltip: 'Choose from Gallery',
                          color: Colors.white,
                          icon: const Icon(Icons.photo_library_outlined),
                          onPressed: capturing
                              ? null
                              : () => Navigator.pop(
                                  context,
                                  const CameraOutput(gallery: true),
                                ),
                        ),
                        Semantics(
                          label: 'Capture plant photograph',
                          button: true,
                          child: InkWell(
                            onTap: loading || capturing ? null : _capture,
                            borderRadius: BorderRadius.circular(42),
                            child: Container(
                              width: 80,
                              height: 80,
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Palette.sage,
                                  shape: BoxShape.circle,
                                ),
                                child: capturing
                                    ? const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: CircularProgressIndicator(),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Switch camera',
                          color: Colors.white,
                          disabledColor: Colors.white38,
                          icon: const Icon(Icons.cameraswitch_outlined),
                          onPressed:
                              cameras.length > 1 && !loading && !capturing
                              ? () {
                                  index = (index + 1) % cameras.length;
                                  unawaited(_initialize());
                                }
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
