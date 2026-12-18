import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';

Future<Uint8List?> pickProfilePhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 768,
    maxHeight: 768,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  return profileThumbnail(await file.readAsBytes());
}

// Keep only a small square preview, independent of the system picker's cache.
Future<Uint8List> profileThumbnail(Uint8List bytes) async {
  const size = 256;
  final codec = await ui.instantiateImageCodec(bytes);
  ui.Image? image, thumbnail;
  ui.Picture? picture;
  try {
    image = (await codec.getNextFrame()).image;
    final bounds = Offset.zero & Size.square(size.toDouble());
    final source = Size(image.width.toDouble(), image.height.toDouble());
    final crop = applyBoxFit(BoxFit.cover, source, bounds.size).source;
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      image,
      Alignment.center.inscribe(crop, Offset.zero & source),
      bounds,
      Paint()..filterQuality = FilterQuality.medium,
    );
    picture = recorder.endRecording();
    thumbnail = await picture.toImage(size, size);
    final data = await thumbnail.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw const FormatException('Invalid photo');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    thumbnail?.dispose();
    picture?.dispose();
    image?.dispose();
    codec.dispose();
  }
}
