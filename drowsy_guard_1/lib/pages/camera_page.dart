import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../services/model_service.dart';
import '../services/function.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';


// import 'package:device_info_plus/device_info_plus.dart';
// import 'dart:io';
// import 'package:flutter/services.dart' show rootBundle;
// import 'package:path_provider/path_provider.dart';

// bool isEmulator = false;

// Future<void> checkIfEmulator() async {
//   final deviceInfo = DeviceInfoPlugin();
//   if (Platform.isAndroid) {
//     final androidInfo = await deviceInfo.androidInfo;
//     isEmulator = !androidInfo.isPhysicalDevice;
//   }
// }

bool isDisposed = false;

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  CameraController? _controller;
  Timer? _timer;
  String _resultText = 'Processing...';
  bool _processing = false; // Add this line
  bool _showAlertTriangle = false;
  //double _sliderValue = 100; // Default to 100%
  static const platform = MethodChannel('flutter.pip/channel');

 Future<void> enterPiPMode() async {
    try {
      await platform.invokeMethod('enterPiPMode');
    } on PlatformException catch (e) {
      print("Failed to enter PiP mode: ${e.message}");
    }
  }


  @override
  void initState() {
    super.initState();
    keepCameraAlwaysOn();
    //checkIfEmulator().then((_) {
    //if (isEmulator) {
    //print("Running on emulator");
    //_startMockCapture(); // ← use placeholder image
    //} else {
    ModelService.initializeModels();
    isDisposed = false;
    _initCamera();
    //}
    if (musicMode){
      playLevelSong(1);
    }
    //});

    // _initCamera();
    // ModelService.initializeModels(); // load all tflite models
  }

  // void _startMockCapture() {
  //   int i = 0;
  //     final imgArray = [
  //       'assets/test0.jpg',
  //       'assets/test1.jpg',
  //       'assets/test2.jpg',
  //       'assets/test3.jpg',
  //       'assets/test4.jpg',
  //       'assets/test5.jpg',
  //     ];
  //   _timer = Timer.periodic(Duration(seconds: 50), (_) async {
  //     print("Getting mock image");
  //     // Load asset as bytes
  //     final byteData = await rootBundle.load(imgArray[i]);
  //     // Write to a temp file
  //     final tempDir = await getTemporaryDirectory();
  //     final tempFile = File('${tempDir.path}/test$i.jpg');
  //     await tempFile.writeAsBytes(byteData.buffer.asUint8List());
  //     final imgpath = tempFile.path; // use this path
  //     print("i: $i img: ${imgArray[i]}");
  //     i = (i + 1) % 6;
  //     final result = await ModelService.processImage(imgpath); // test image
  //     setState(() {
  //       _resultText = result;
  //     });
  //   });
  // }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.front,
    );
    _controller = CameraController(frontCamera, ResolutionPreset.medium);
    await _controller!.initialize();

    setState(() {});
    _startFrameCapture();
  }

  void _startFrameCapture() {
    _timer = Timer.periodic(Duration(milliseconds:3060), (_) async {
      if (!mounted || !_controller!.value.isInitialized) return;

      // Add check to prevent overlapping processing
      if (_processing) return;
      _processing = true;

      try {
        final XFile image = await _controller!.takePicture();
        final now= DateTime.now();
        final formatter=DateFormat('HH:mm:ss.SSS');
        final result = await ModelService.processImage(image.path);
        final then=DateTime.now();
        print("Start Frame: ${formatter.format(now)}");
        print("End Frame: ${formatter.format(then)}");
        print("Frame Duration: ${then.difference(now).inMilliseconds} ms");
        print("Frame Duration: ${then.difference(now).inSeconds} seconds");

        if (mounted) {
          setState(() {
            _resultText = result;
            _showAlertTriangle = result.contains("Drowsy") || result.contains("Yawning") || result.contains("Drowsy and Yawning");
          });
        }
        // Call the notification handler
        await handleDrowsinessNotification(result);
      } catch (e) {
      // Optionally handle error
      print("Error in frame capture: $e");
      } finally {
        _processing = false;
      }
    });
  }

  @override
  void dispose() {
    isDisposed = true;
    _controller?.dispose();
    _timer?.cancel();
    musicPlayer.stop();
    alertAudioPlayer.stop();
    super.dispose();
  }


@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: Text('Live Camera'),
      backgroundColor: const Color(0xffb6e4f8),
      leading: BackButton(onPressed: () => Navigator.pop(context)),
    ),
    body: Stack(
      children: [
        Column(
          children: [
            if (_controller != null && _controller!.value.isInitialized)
              Expanded(
                child: AspectRatio(
                  aspectRatio: _controller!.value.aspectRatio,
                  child: Transform.scale(
                    scaleX: -1, // Reflect across Y-axis
                    child: CameraPreview(_controller!),
                  ),
                ),
              ),
            Container(
              height: 60,
              color: Colors.black.withOpacity(0.7),
              alignment: Alignment.center,
              child: Text(
                _resultText,
                style: TextStyle(fontSize: 24, color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
            // // Volume slider
            // Padding(
            //   padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            //   child: Row(
            //     children: [
            //       Icon(Icons.volume_down, color: Colors.white),
            //       Expanded(
            //         child: Slider(
            //           value: _sliderValue,
            //           min: 0,
            //           max: 100,
            //           divisions: 100,
            //           label: "${_sliderValue.round()}%",
            //           onChanged: (value) {
            //             setState(() {
            //               _sliderValue = value;
            //               setAlertVolume(_sliderValue); // Call your function
            //             });
            //           },
            //         ),
            //       ),
            //       Icon(Icons.volume_up, color: Colors.white),
            //     ],
            //   ),
            // ),
          ],
        ),
        if (_showAlertTriangle)
          Center(
            child: BlinkingTriangle(),
          ),
            Positioned(
            top: 20,
            right: 20,
            child: IconButton(
              icon: Icon(Icons.picture_in_picture, color: Colors.white),
              onPressed: enterPiPMode,
            ),
          ),
        ],
      ),
    );
  }
}