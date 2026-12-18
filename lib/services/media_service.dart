import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'local_store.dart';

class MediaService {
  MediaService(this.store, {ImagePicker? picker})
    : picker = picker ?? ImagePicker();
  final LocalStore store;
  final ImagePicker picker;
  Future<List<CameraDescription>> cameras() => availableCameras();
  Future<XFile?> pickGallery() => picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 90,
    requestFullMetadata: false,
  );
  Future<XFile?> recoverPickerImage() async {
    if (!Platform.isAndroid) return null;
    final response = await picker.retrieveLostData();
    if (response.exception != null) throw response.exception!;
    return response.files?.firstOrNull;
  }

  Future<String> import(XFile file) async {
    final bytes = await prepareImage(file);
    final name =
        '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1000000)}.png';
    await store.image(name).writeAsBytes(bytes, flush: true);
    return name;
  }

  Future<Uint8List> prepareImage(XFile file) async {
    if (await file.length() > 64 * 1024 * 1024) {
      throw const FormatException('Choose an image smaller than 64 MB.');
    }
    final bytes = await file.readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? image;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final ratio = math.min(
        1.0,
        1600 / math.max(descriptor.width, descriptor.height),
      );
      codec = await descriptor.instantiateCodec(
        targetWidth: (descriptor.width * ratio).round(),
        targetHeight: (descriptor.height * ratio).round(),
      );
      image = (await codec.getNextFrame()).image;
      final encoded = await image.toByteData(format: ui.ImageByteFormat.png);
      if (encoded == null) {
        throw const FormatException('This image could not be decoded.');
      }
      return encoded.buffer.asUint8List();
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }
}
