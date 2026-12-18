import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';

/// Reads only PALOMA's baked, unindexed demo mesh, not arbitrary glTF scenes.
class DemoMesh {
  DemoMesh(this.triangles);
  final List<DemoTriangle> triangles;
  static final _assets = <String, Future<DemoMesh>>{};
  static final _decoded = <String, DemoMesh>{};

  static Future<DemoMesh> load(String asset, {bool reload = false}) {
    if (reload) {
      _assets.remove(asset);
      _decoded.remove(asset);
    }
    final cached = _decoded[asset];
    if (cached != null) return Future.value(cached);
    return _assets.putIfAbsent(asset, () async {
      final mesh = decode(await rootBundle.load(asset));
      _decoded[asset] = mesh;
      return mesh;
    });
  }

  static DemoMesh decode(ByteData data) {
    if (data.lengthInBytes < 28 ||
        data.getUint32(0, Endian.little) != 0x46546c67 ||
        data.getUint32(4, Endian.little) != 2 ||
        data.getUint32(8, Endian.little) != data.lengthInBytes ||
        data.getUint32(16, Endian.little) != 0x4e4f534a) {
      throw const FormatException('Invalid demo GLB');
    }
    final jsonLength = data.getUint32(12, Endian.little);
    final binaryHeader = 20 + jsonLength;
    if (binaryHeader + 8 > data.lengthInBytes ||
        data.getUint32(binaryHeader + 4, Endian.little) != 0x004e4942) {
      throw const FormatException('Missing demo geometry');
    }
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final document =
        jsonDecode(utf8.decode(bytes.sublist(20, binaryHeader)))
            as Map<String, dynamic>;
    if (document['asset']['generator'] != 'PALOMA original demo study') {
      throw const FormatException('Not a PALOMA demo mesh');
    }
    final binaryStart = binaryHeader + 8;
    final binaryLength = data.getUint32(binaryHeader, Endian.little);
    if (binaryStart + binaryLength != data.lengthInBytes) {
      throw const FormatException('Truncated demo geometry');
    }
    Float32List attribute(int index) {
      final accessor = document['accessors'][index];
      final view = document['bufferViews'][accessor['bufferView']];
      if (accessor['componentType'] != 5126 ||
          accessor['type'] != 'VEC3' ||
          view['buffer'] != 0 ||
          view['byteStride'] != null) {
        throw const FormatException('Unsupported demo attribute');
      }
      final count = accessor['count'] as int;
      final start =
          binaryStart +
          (view['byteOffset'] as int? ?? 0) +
          (accessor['byteOffset'] as int? ?? 0);
      if (count <= 0 ||
          start < binaryStart ||
          start + count * 12 > binaryStart + binaryLength) {
        throw const FormatException('Invalid demo attribute bounds');
      }
      final result = Float32List(count * 3);
      for (var i = 0; i < result.length; i++) {
        result[i] = data.getFloat32(start + i * 4, Endian.little);
        if (!result[i].isFinite) {
          throw const FormatException('Invalid demo vertex');
        }
      }
      return result;
    }

    final triangles = <DemoTriangle>[];
    for (final primitive in document['meshes'][0]['primitives']) {
      if ((primitive['mode'] ?? 4) != 4 || primitive['indices'] != null) {
        throw const FormatException('Unsupported demo primitive');
      }
      final positions = attribute(primitive['attributes']['POSITION'] as int);
      final normals = attribute(primitive['attributes']['NORMAL'] as int);
      if (positions.length % 9 != 0 || normals.length != positions.length) {
        throw const FormatException('Incomplete demo triangles');
      }
      final color =
          document['materials'][primitive['material']]['pbrMetallicRoughness']['baseColorFactor']
              as List;
      for (var i = 0; i < positions.length; i += 9) {
        triangles.add(
          DemoTriangle(
            positions.sublist(i, i + 9),
            normals.sublist(i, i + 3),
            List<double>.generate(
              3,
              (channel) => (color[channel] as num).toDouble(),
            ),
          ),
        );
      }
    }
    if (triangles.isEmpty) throw const FormatException('Empty demo mesh');
    return DemoMesh(List.unmodifiable(triangles));
  }
}

class DemoTriangle {
  DemoTriangle(this.positions, this.normal, this.color);
  final List<double> positions, normal, color;
}
