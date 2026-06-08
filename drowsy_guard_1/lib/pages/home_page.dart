import 'package:drowsy_guard_1/main.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart';
import 'package:lottie/lottie.dart';
import 'camera_page.dart';
import '../services/function.dart';
import '../services/emergency_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
// optional, see below


class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final EmergencyService service = EmergencyService();
  @override
  void initState() {
    super.initState();
    service.startMonitoring(context);
  }

  @override
  void dispose() {
    service.stopMonitoring();
    super.dispose();
  }


  double _sliderValue = 100; // Default to 100%

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Settings'),
        content: StatefulBuilder(
          builder: (context, setStateDialog) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Alert Volume'),
              Row(
                children: [
                  const Icon(Icons.volume_down),
                  Expanded(
                    child: Slider(
                      value: _sliderValue,
                      min: 40,
                      max: 100,
                      divisions: 100,
                      label: "${_sliderValue.round()}%",
                      onChanged: (value) {
                        setState(() {
                          _sliderValue = value;
                          setAlertVolume(_sliderValue);
                        });
                        setStateDialog(() {}); // Update the dialog UI
                      },
                    ),
                  ),
                  const Icon(Icons.volume_up),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _editEmergencyContact(),
                icon: const Icon(Icons.edit),
                label: const Text("Edit Emergency Contact"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

Future<void> pickContactNumber(TextEditingController controller, BuildContext context, Function(bool) setDialogState) async {
    // final permissionGranted = await FlutterContacts.requestPermission();
    // if (!permissionGranted) {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('Permission to read contacts was denied')),
    //   );
    //   return;
    // }
    final contact = await FlutterContacts.openExternalPick();
    if (contact != null && contact.phones.isNotEmpty) {
      controller.text = contact.phones.first.number ?? '';
      setDialogState(true);
    }
  }

  Future<void> _editEmergencyContact() async {
    final prefs = await SharedPreferences.getInstance();
    final currentContact = prefs.getString('emergency_contact') ?? '';
    final TextEditingController controller = TextEditingController(text: currentContact);

    String? updatedContact = await showDialog<String>(
      context: context,
      builder: (ctx) {
        bool isValid = controller.text.trim().isNotEmpty;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Emergency Contact'),
              content: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(hintText: 'Enter phone number'),
                      onChanged: (value) {
                        setDialogState(() {});
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.contacts),
                    tooltip: 'Pick from contacts',
                    onPressed: () => pickContactNumber(controller, context, (_) => setDialogState(() {})),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: controller.text.trim().isEmpty
                      ? null
                      : () => Navigator.of(ctx).pop(controller.text.trim()),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    // If user pressed "Save" and input is not empty
    if (updatedContact != null && updatedContact.isNotEmpty) {
      await prefs.setString('emergency_contact', updatedContact);
      service.emergencyNumber = updatedContact;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Emergency contact updated")),
        );
      }
    }
  }






  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffb6e4f8),
      body: ListView(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 15.0, left: 10.0, right: 10.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const CircleAvatar(
                  backgroundColor: Colors.transparent,
                  backgroundImage: AssetImage("assets/logo1.png"),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  color: Colors.white,
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const MyApp()),
                      (Route<dynamic> route) => false,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 25.0),
          const Padding(
            padding: EdgeInsets.only(left: 30.0),
            child: Row(
              children: <Widget>[
                Text('Welcome to',
                    style: TextStyle(
                        fontFamily: 'LexendDeca',
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 28.0)),
                SizedBox(width: 10.0),
                Text('DrowsyGuard',
                    style: TextStyle(
                        fontFamily: 'LexendDeca',
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 28.0))
              ],
            ),
          ),
          const SizedBox(height: 40.0),
          Container(
            height: MediaQuery.of(context).size.height - 185.0,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(75.0)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 40.0),
                  child: Text(
                    "Let's get started...",
                    style: TextStyle(
                      fontFamily: "LexendDeca",
                      fontSize: 20.0,
                    ),
                  ),
                ),
                SizedBox(
                  height: 200,
                  child: Lottie.asset(
                    "assets/lottie/sleepybird.json",
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    // Start Camera Button
                    InkWell(
                      onTap: () {
                        musicMode = false;
                        _promptForEmergencyContact(() {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CameraPage()),
                          );
                        });
                      },
                      child: Container(
                        height: 120.0,
                        width: 120.0,
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: Colors.grey,
                              style: BorderStyle.solid,
                              width: 1.0),
                          borderRadius: BorderRadius.circular(10.0),
                          color: const Color(0xFF1C1428),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.camera,
                              size: 50.0,
                              color: Colors.white,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Start Camera',
                              style: TextStyle(
                                fontFamily: 'LexendDeca',
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Music Mode Button
                    InkWell(
                      onTap: () {
                        musicMode = true;
                        _promptForEmergencyContact(() {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CameraPage()),
                          );
                        });
                      },
                      child: Container(
                        height: 120.0,
                        width: 120.0,
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: Colors.grey,
                              style: BorderStyle.solid,
                              width: 1.0),
                          borderRadius: BorderRadius.circular(10.0),
                          color: const Color(0xFF1C1428),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.music_note,
                              size: 50.0,
                              color: Colors.white,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Music Mode',
                              style: TextStyle(
                                fontFamily: 'LexendDeca',
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showSettingsDialog,
        backgroundColor: const Color(0xFF1C1428),
        child: const Icon(Icons.settings, color: Colors.white),
      ),
    );
  }

  Future<void> _promptForEmergencyContact(Function onContinue) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? savedContact = prefs.getString('emergency_contact');
    if (savedContact != null && savedContact.isNotEmpty) {
      EmergencyService().emergencyNumber = savedContact;
      onContinue(); // Already saved, just continue
      return;
    }

    String contact = "";
    bool isValid = false;
    TextEditingController controller = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Enter Emergency Contact"),
              content: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        hintText: "Enter phone number",
                      ),
                      onChanged: (value) {
                        contact = value;
                        setDialogState(() {});
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.contacts),
                    tooltip: 'Pick from contacts',
                    onPressed: () => pickContactNumber(controller, context, (_) => setDialogState(() {})),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: controller.text.trim().isEmpty
                      ? null
                      : () async {
                          await prefs.setString('emergency_contact', controller.text.trim());
                          EmergencyService().emergencyNumber = controller.text.trim();
                          Navigator.of(context).pop();
                          onContinue();
                        },
                  child: const Text("Continue"),
                ),
              ],
            );
          },
        );
      },
    );
  }

}