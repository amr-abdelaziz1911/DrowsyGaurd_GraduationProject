import 'dart:math';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'dart:ui';
import 'package:http/http.dart' as http;


// Can include functions to resize and normalize image pixels before passing to TFLite

int getInputSize(Interpreter interpreter) {
  final shape = interpreter.getInputTensor(0).shape;
  // Assumes input shape is [1, height, width, channels]
  return shape[1];
}

List<List<List<List<double>>>> preprocessDynamic(
  img.Image image,
  int width,
  int height,
) {
  final resized = img.copyResize(image, width: width, height: height);
  return [
    List.generate(
      height,
      (y) => List.generate(width, (x) {
        final pixel = resized.getPixel(x, y);
        return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
      }),
    ),
  ];
}

Rect boundingBoxFromLandmarks(
  List<List<double>> landmarks,
  List<int> indices,
  int imgWidth,
  int imgHeight, {
  int padding = 10,
}) {
  final pts =
      indices.map((i) => Offset(landmarks[i][0], landmarks[i][1])).toList();
  final xs = pts.map((p) => p.dx).toList();
  final ys = pts.map((p) => p.dy).toList();

  final minX = (xs.reduce(min) - padding).clamp(0, imgWidth - 1);
  final maxX = (xs.reduce(max) + padding).clamp(0, imgWidth - 1);
  final minY = (ys.reduce(min) - padding).clamp(0, imgHeight - 1);
  final maxY = (ys.reduce(max) + padding).clamp(0, imgHeight - 1);

  return Rect.fromLTRB(
    minX.toDouble(),
    minY.toDouble(),
    maxX.toDouble(),
    maxY.toDouble(),
  );
}

img.Image getCroppedImage(img.Image croppedFace, Rect box) {
  final croppedRegion = img.copyCrop(
    croppedFace,
    x: box.left.toInt(),
    y: box.top.toInt(),
    width: box.width.toInt().clamp(1, croppedFace.width - box.left.toInt()),
    height: box.height.toInt().clamp(1, croppedFace.height - box.top.toInt()),
  );
  return croppedRegion;
}

Future<void> saveImage(img.Image image, String filename) async {
  try {
    final bytes = img.encodeJpg(image);
    // Use 10.0.2.2 to access host from Android emulator
    final uri = Uri.parse('http://10.0.2.2:5000/upload');

    final request =
        http.MultipartRequest('POST', uri)
          ..files.add(
            http.MultipartFile.fromBytes('image', bytes, filename: filename),
          )
          ..fields['filename'] = filename;

    final response = await request.send();

    if (response.statusCode == 200) {
      print('✅ Image sent and saved to PC: $filename');
    } else {
      print('❌ Failed to save image: ${response.statusCode}');
    }
  } catch (e) {
    print('Error sending image to PC: $e');
  }
}