import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Saves [image] as a PNG without see-through pixels. Google Play refuses
/// screenshots and feature graphics that could have them.
Future<void> writePlainPng(String path, ui.Image image) async {
  final (width, height) = (image.width, image.height);
  final rgba = (await image.toByteData())!.buffer.asUint8List();

  // Each row starts with a 0: no filter.
  final rows = Uint8List(height * (width * 3 + 1));
  var to = 0;
  for (var y = 0; y < height; y++) {
    to++;
    for (var x = 0; x < width; x++) {
      final from = (y * width + x) * 4;
      rows[to++] = rgba[from];
      rows[to++] = rgba[from + 1];
      rows[to++] = rgba[from + 2];
    }
  }

  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // Bits per color.
    ..setUint8(9, 2); // Red, green and blue only.
  final file = BytesBuilder()
    ..add([137, 80, 78, 71, 13, 10, 26, 10])
    ..add(_chunk('IHDR', header.buffer.asUint8List()))
    ..add(_chunk('IDAT', ZLibCodec(level: 9).encode(rows)))
    ..add(_chunk('IEND', const []));
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(file.takeBytes());
}

List<int> _chunk(String type, List<int> data) {
  final body = [...type.codeUnits, ...data];
  Uint8List number(int value) =>
      (ByteData(4)..setUint32(0, value)).buffer.asUint8List();
  return [...number(data.length), ...body, ...number(_crc(body))];
}

int _crc(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = crc.isOdd ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
