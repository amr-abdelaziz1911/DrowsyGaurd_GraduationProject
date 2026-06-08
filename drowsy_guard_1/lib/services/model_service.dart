import 'dart:io';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'dart:ui';
import 'dart:isolate';
import 'package:flutter/widgets.dart';
import '../services/image_utils.dart'; 

class ModelService {
  static late Interpreter _yolo,
      _landmarks,
      _faceType,
      _drowsinessLeft,
      _drowsinessRight,
      _drowsinessMouth;
  static bool _isInitialized = false;
  static const List<String> FACE_CLASSES = ["plain", "sunglasses", "glasses"];

  static Future<void> initializeModels() async {
    try {
      _yolo = await Interpreter.fromAsset('assets/yolo_float32.tflite');
      _landmarks = await Interpreter.fromAsset('assets/face_landmark.tflite');
      _faceType = await Interpreter.fromAsset('assets/face_type_model.tflite');
      _drowsinessLeft = await Interpreter.fromAsset(
        'assets/drowsiness_model.tflite',
      );
      _drowsinessRight = await Interpreter.fromAsset(
        'assets/drowsiness_model.tflite',
      );
      _drowsinessMouth = await Interpreter.fromAsset(
        'assets/drowsiness_model.tflite',
      );
      print("All Models intialized successfully\n");
      _isInitialized = true;
    } catch (e) {
      print('Failed to initialize model: $e');
      rethrow;
    }
  }

  static bool get isInitialized => _isInitialized;

  static List<double> runDrowsiness(img.Image eyeOrMouthCrop) {
    final inputSize = getInputSize(_drowsinessLeft);
    final input = preprocessDynamic(eyeOrMouthCrop,inputSize,inputSize);
    var output = List.generate(1, (_) => List.filled(4, 0.0));
    // start model
    final start = DateTime.now();
    _drowsinessMouth.run(input, output);
    final end = DateTime.now();
    print(
      "actual Drowsy for mouth took: ${end.difference(start).inMilliseconds} ms",
    );
    return List<double>.from(output[0]);
  }

  static String classifyFaceType(img.Image faceCrop) {
    final inputSize = getInputSize(_faceType);
    final input = preprocessDynamic(faceCrop, inputSize, inputSize);
    var output = List.generate(1, (_) => List.filled(3, 0.0));
    // start model
    final start = DateTime.now();
    _faceType.run(input, output);
    int bestIdx = 0;
    for (var i = 1; i < 3; i++) {
      if (output[0][i] > output[0][bestIdx]) bestIdx = i;
    }
    final end = DateTime.now();
    print(
      "actual face type for mouth took: ${end.difference(start).inMilliseconds} ms",
    );

    return FACE_CLASSES[bestIdx];
  }

  static List<Rect> runYolo(img.Image image) {
    final inputShape = _yolo.getInputTensor(0).shape;
    final inputHeight = inputShape[1];
    final inputWidth = inputShape[2];

    final resized = img.copyResize(image,width: inputWidth,height: inputHeight);

    final inputTensor = [
      List.generate(
        inputHeight,
        (y) => List.generate(inputWidth, (x) {
          final pixel = resized.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        }),
      ),
    ];

    final outputTensor = List.generate(
      1,
      (_) => List.generate(300, (_) => List.filled(6, 0.0)),
    );

    _yolo.run(inputTensor, outputTensor);

    List<Rect> boxes = [];
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();

    for (final detection in outputTensor[0]) {
      final conf = detection[4];
      final classId = detection[5];

      if (conf > 0.3 && classId.toInt() == 0) {
        final left = (detection[0] * imageWidth).clamp(0.0, imageWidth);
        final top = (detection[1] * imageHeight).clamp(0.0, imageHeight);
        final right = (detection[2] * imageWidth).clamp(0.0, imageWidth);
        final bottom = (detection[3] * imageHeight).clamp(0.0, imageHeight);

        boxes.add(Rect.fromLTRB(left, top, right, bottom));
      }
    }

    boxes.sort((a, b) => b.width.compareTo(a.width));
    return boxes;
  }

  static List<List<double>> runLandmarks(img.Image faceImage) {
    final inputSize = getInputSize(_landmarks);
    final resized = img.copyResize(
      faceImage,
      width: inputSize,
      height: inputSize,
    );

    final input = [
      List.generate(
        inputSize,
        (y) => List.generate(inputSize, (x) {
          final pixel = resized.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        }),
      ),
    ];

    final output = List.generate(
      1,
      (_) => List.generate(
        1,
        (_) => List.generate(1, (_) => List.filled(1434, 0.0)),
      ),
    );

    _landmarks.run(input, output);

    final flattenedOutput = output[0][0][0];
    final landmarks = flattenedOutput.reshape([478, 3]);

    for (int i = 0; i < landmarks.length; i++) {
      landmarks[i][0] *= faceImage.width / inputSize;
      landmarks[i][1] *= faceImage.height / inputSize;
    }

    return landmarks;
  }

  static const leftEyeIdx = [33, 133, 159, 145, 153, 154];
  static const rightEyeIdx = [362, 263, 386, 374, 380, 381];
  static const mouthIdx = [78, 308, 13, 14, 87, 317];

  static Future<String> processImage(String imagePath) async {
    String id = imagePath[imagePath.length - 5];
    print("i am in processImage at \t${DateTime.now()} ");

    final file = File(imagePath);
    if (!await file.exists()) {
      print("Image not found: $imagePath");
      return "Image not found";
    }
    final imageBytes = await file.readAsBytes();
    final image = img.decodeImage(imageBytes);
    if (image == null) {
      print("Failed to decode image");
      return "Failed to decode image";
    }

    final startYolo = DateTime.now();
    print("running Yolo at \t$startYolo");
    final faceBoxes = runYolo(image);
    final endYolo = DateTime.now();
    print("Done Yolo at \t$endYolo");
    print("Yolo took: ${endYolo.difference(startYolo).inMilliseconds} ms");

    if (faceBoxes.isEmpty) {
      print("No face detected");
      return "No face detected";
    }

    final faceBox = faceBoxes.first;
    final croppedFace = img.copyCrop(
      image,
      x: faceBox.left.toInt().clamp(0, image.width - 1),
      y: faceBox.top.toInt().clamp(0, image.height - 1),
      width: faceBox.width.toInt().clamp(1, image.width),
      height: faceBox.height.toInt().clamp(1, image.height),
    );

    final startFaceType = DateTime.now();
    print("running facetype at \t$startFaceType");
    final faceType = classifyFaceType(croppedFace);
    final endFaceType = DateTime.now();
    print("done facetype at \t$endFaceType");
    print(
      "factype took: ${endFaceType.difference(startFaceType).inMilliseconds} ms",
    );

    print("Face type: $faceType");

    final startLand = DateTime.now();
    print("running landmarks at \t$startLand");
    final landmarks = runLandmarks(croppedFace);
    final endLand = DateTime.now();
    print("running landmarks done at \t$endLand");
    print(
      "runLandmarks took: ${endLand.difference(startLand).inMilliseconds} ms",
    );

    if (faceType == "plain" || faceType == "glasses") {
      // No sunglasses detected
      final regionIndices = {
        'left': leftEyeIdx,
        'right': rightEyeIdx,
        'mouth': mouthIdx,
      };

      final drowsinessResults = await DrowsinessParallelRunner.runAllFull(
        landmarks: landmarks,
        croppedFace: croppedFace,
        regionIndices: regionIndices,
      );

      final leftScores = drowsinessResults['left']!;
      final rightScores = drowsinessResults['right']!;
      final mouthScores = drowsinessResults['mouth']!;

      // Prediction logic
      final leftEyePred = leftScores[0] > leftScores[2] ? 0 : 1;
      final rightEyePred = rightScores[0] > rightScores[2] ? 0 : 1;
      final mouthPred = mouthScores[1] > mouthScores[3] ? 0 : 1;

      String status = "Awake";
      if (leftEyePred == 0 && rightEyePred == 0 && mouthPred == 1) {
        status = "Drowsy and Yawning";
      } else if (leftEyePred == 0 && rightEyePred == 0) {
        status = "Drowsy";
      } else if (mouthPred == 1) {
        status = "Yawning";
      }

      print("id: $id Status: $status faceType: $faceType");
      return "$faceType $status";
    } else {
      // Sunglasses detected
      // Get bounding boxes for mouth only
      final mouthBox = boundingBoxFromLandmarks(
        landmarks,
        mouthIdx,
        croppedFace.width,
        croppedFace.height,
      );

      // get cropped mouth image
      img.Image mouthCrop = getCroppedImage(croppedFace, mouthBox);
      // start model
      final startDrowsy = DateTime.now();
      print("Running drowsiness for mouth at \t$startDrowsy");
      final mouthScores = runDrowsiness(mouthCrop);
      final endDrowsy = DateTime.now();
      print("finished drowsiness for mouth at \t$endDrowsy");
      print(
        "mouth drowsiness took: ${endDrowsy.difference(startDrowsy).inMilliseconds} ms",
      );

      final mouthPred = mouthScores[1] > mouthScores[3] ? 0 : 1;

      String status = mouthPred == 1 ? "Yawning" : "Awake";

      print("id: $id Status: $status faceType: $faceType");
      return "$faceType $status";
    }
  }
}

extension ListUtils<T> on List<T> {
  List<List<T>> reshape(List<int> shape) {
    if (shape.length != 2 || shape[0] * shape[1] != length) {
      throw ArgumentError('Shape mismatch');
    }
    return List.generate(
      shape[0],
      (i) => sublist(i * shape[1], (i + 1) * shape[1]),
    );
  }
}

void fullDrowsinessIsolate(Map<String, dynamic> message) async {
  final SendPort sendPort = message['sendPort'];
  final List<dynamic> rawLandmarks = message['landmarks'];
  // Convert List<dynamic> to List<List<double>>
  final List<List<double>> landmarks =
      rawLandmarks
          .map(
            (list) =>
                (list as List<dynamic>)
                    .map((value) => (value as num).toDouble())
                    .toList(),
          )
          .toList();
  final List<int> regionIndex = List<int>.from(message['regionIndex']);
  final String label = message['label'];
  final img.Image croppedFace = message['croppedFace'];
  final interpreter = message['interpreter'] as Interpreter;

  final box = boundingBoxFromLandmarks(
    landmarks,
    regionIndex,
    croppedFace.width,
    croppedFace.height,
  );

  final croppedRegion = getCroppedImage(croppedFace, box);
  // start drowsiness model
  final startDrowsy = DateTime.now();
  print("Running drowsiness for $label at \t$startDrowsy");
  // Dynamically get input size for the model in the isolate
  final inputShape = interpreter.getInputTensor(0).shape;
  final inputHeight = inputShape[1];
  final inputWidth = inputShape[2];
  final input = preprocessDynamic(croppedRegion, inputWidth, inputHeight);
  var output = List.generate(1, (_) => List.filled(4, 0.0));
  final start = DateTime.now();
  interpreter.run(input, output);
  final end = DateTime.now();
  print(
    "actual Drowsy for $label took: ${end.difference(start).inMilliseconds} ms",
  );
  final result = List<double>.from(output[0]);
  sendPort.send({'label': label, 'result': result});
  final endDrowsy = DateTime.now();
  print("finished drowsiness for $label at \t$endDrowsy");
  print(
    "$label drowsiness took: ${endDrowsy.difference(startDrowsy).inMilliseconds} ms",
  );
}

class DrowsinessParallelRunner {
  static Future<Map<String, List<double>>> runAllFull({
    required List<dynamic> landmarks,
    required img.Image croppedFace,
    required Map<String, List<int>> regionIndices,
  }) async {
    final receivePort = ReceivePort();
    final results = <String, List<double>>{};

    for (final entry in regionIndices.entries) {
      Isolate.spawn(fullDrowsinessIsolate, {
        'sendPort': receivePort.sendPort,
        'landmarks': landmarks,
        'regionIndex': entry.value,
        'label': entry.key,
        'croppedFace': croppedFace,
        'interpreter':
            entry.key == 'left'
                ? ModelService._drowsinessLeft
                : entry.key == 'right'
                ? ModelService._drowsinessRight
                : ModelService._drowsinessMouth,
      });
    }

    await for (final message in receivePort) {
      final data = message as Map<String, dynamic>;
      results[data['label']] = data['result'];
      if (results.length == regionIndices.length) {
        receivePort.close();
        break;
      }
    }

    return results;
  }
}
