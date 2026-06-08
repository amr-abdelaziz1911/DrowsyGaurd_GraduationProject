import 'package:drowsy_guard_1/pages/camera_page.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

final AudioPlayer musicPlayer = AudioPlayer(); // separate player for music
final AudioPlayer alertAudioPlayer = AudioPlayer();
int successiveDrowsyAlarms = 0;
int awakeCounter = 0;
bool isMusicPlaying = false;
bool musicMode = false; 

void keepCameraAlwaysOn() {
  // This will keep the screen on and prevent the device from sleeping
  WakelockPlus.enable();
}

Future<void> levelChecking() async {
  if (successiveDrowsyAlarms <= 2) {
      await playLevelSong(1); // personalized API logic can go here
    } else if (successiveDrowsyAlarms >= 3 && successiveDrowsyAlarms <= 6) {
      await playLevelSong(2);
    } else if (successiveDrowsyAlarms > 6) {
      await playLevelSong(3);
    }
}
// Notify when drowsiness is detected
Future<void> handleDrowsinessNotification(String result) async {
  if (result.contains("Drowsy") ||
      result.contains("Yawning") ||
      result.contains("Drowsy and Yawning")) {
    // Pause music if playing
    if (musicMode && musicPlayer.state == PlayerState.playing) {
      isMusicPlaying = true;
      await musicPlayer.pause();
    } else {
      isMusicPlaying = false;
    }

    if (alertAudioPlayer.state != PlayerState.playing && !isDisposed) {
        await alertAudioPlayer.play(
        AssetSource('alert.mp3'),
        volume: alertVolume, // Use the current volume
      );
    }
    if(musicMode){
      successiveDrowsyAlarms++;
      // Play music only once per level
      levelChecking();
    }

  } else if (result.contains("Awake") || result.contains("No face detected")) {
    // successiveDrowsyAlarms = 0;
    if(musicMode && result.contains("Awake")) {
      awakeCounter++;
    }
    if(musicMode && awakeCounter == 4) {
      if(successiveDrowsyAlarms > 0) {
        successiveDrowsyAlarms--;
      }
      awakeCounter = 0;
      levelChecking();
    }
    if (alertAudioPlayer.state == PlayerState.playing) {
      await alertAudioPlayer.stop();
    }
    // Resume music if it was playing before
    if (musicMode && isMusicPlaying && musicPlayer.state == PlayerState.paused && !isDisposed) {
      await musicPlayer.resume();
    }
  }
}

Future<void> playLevelSong(int level) async {
  String songFile;

  switch (level) {
    case 1:
      songFile = 'level1_120.mp3'; // Use personalized API logic here if needed
      break;
    case 2:
      songFile = 'level2_150.mp3';
      break;
    case 3:
      songFile = 'level3_180.mp3';
      break;
    default:
      return;
  }
  while(alertAudioPlayer.state == PlayerState.playing) {
    if(alertAudioPlayer.state == PlayerState.completed){
      break;
    }
    await Future.delayed(Duration(milliseconds: 100));
  }
  if (musicPlayer.state == PlayerState.playing) {
    await musicPlayer.stop();
  }
  if(!isDisposed) {
    await musicPlayer.play(AssetSource(songFile), volume: 1.0);
  }
}


//flashy Screen
class BlinkingTriangle extends StatefulWidget {
  const BlinkingTriangle({super.key});

  @override
  _BlinkingTriangleState createState() => _BlinkingTriangleState();
}

class _BlinkingTriangleState extends State<BlinkingTriangle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    )..repeat(reverse: true);

    _opacityAnimation = Tween<double>(
      begin: 1.0,
      end: 0.2,
    ).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacityAnimation,
      child: Icon(Icons.warning_amber_rounded, color: Colors.red, size: 300),
    );
  }
}

//volume alert controller 

double alertVolume = 1.0; // Default to 100%
void setAlertVolume(double percent) {
  // percent: 0.0 to 100.0
  alertVolume = (percent.clamp(0, 100)) / 100.0;
  alertAudioPlayer.setVolume(alertVolume);
}

double musicVolume = 1.0;
void setMusictVolume(double percent) {
  // percent: 0.0 to 100.0
  musicVolume = (percent.clamp(0, 100)) / 100.0;
  musicPlayer.setVolume(musicVolume);
}

