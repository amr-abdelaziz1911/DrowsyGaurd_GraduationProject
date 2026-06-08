import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:telephony/telephony.dart';

class EmergencyService {
  static final EmergencyService _instance = EmergencyService._internal();
  factory EmergencyService() => _instance;
  EmergencyService._internal();

  StreamSubscription? _accelSub;
  bool _dialogShown = false;
  Timer? _timer;

  String? emergencyNumber;
  final Telephony telephony = Telephony.instance;

  void startMonitoring(BuildContext context) {
    _accelSub = accelerometerEvents.listen((event) {
      double gForce = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      if (gForce > 20 && !_dialogShown) {
        _dialogShown = true;
        _showEmergencyDialog(context);
      }
    });
  }

  void stopMonitoring() {
    _accelSub?.cancel();
    _timer?.cancel();
    _dialogShown = false;
  }

  void _showEmergencyDialog(BuildContext context) {
    _timer = Timer(const Duration(seconds: 5), () {
      if (emergencyNumber != null && emergencyNumber!.isNotEmpty) {
        sendEmergencySMS(context);
      }
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text("Possible Accident Detected"),
        content: const Text("Are you okay? If you don't respond in 5 seconds, your emergency contact will be notified."),
        actions: [
          TextButton(
            onPressed: () {
              _timer?.cancel();
              _dialogShown = false;
              Navigator.of(ctx).pop();
            },
            child: const Text("I'm OK"),
          ),
        ],
      ),
    );
  }

  Future<void> sendEmergencySMS(BuildContext context) async {
    final smsStatus = await Permission.sms.request();
    final locationStatus = await Permission.location.request();

    if (!smsStatus.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("SMS permission denied.")));
      return;
    }

    if (!locationStatus.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Location permission denied.")));
      return;
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to get location: $e")));
    }

    String message = "Possible accident detected. Copy this coordinates to Google Maps:\n";
    if (position != null) {
      message += "Location: ${position.latitude}, ${position.longitude}";
    }

    try {
      await telephony.sendSms(
        to: emergencyNumber!,
        message: message,
        statusListener: (SendStatus status) {
          if (status == SendStatus.SENT) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Emergency SMS sent.")));
          } else if (status == SendStatus.DELIVERED) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Emergency SMS delivered.")));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to send Emergency SMS.")));
          }
        },
        isMultipart: true,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error sending SMS: $e")));
    }
  }
}
