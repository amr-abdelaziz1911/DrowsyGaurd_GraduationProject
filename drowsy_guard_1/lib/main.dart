 import 'package:flutter/material.dart';
import 'package:liquid_swipe/liquid_swipe.dart';
import 'package:lottie/lottie.dart';
import 'pages/home_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: "LexendDeca",
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const OnboardingScreen(),
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  static const TextStyle goldcoinGreyStyle = TextStyle(
    color: Colors.grey,
    fontSize: 20.0,
    fontWeight: FontWeight.bold,
    fontFamily: "LexendDeca",
  );

  static const TextStyle goldCoinWhiteStyle = TextStyle(
    color: Colors.white,
    fontSize: 20.0,
    fontWeight: FontWeight.bold,
    fontFamily: "LexendDeca",
  );

  static const TextStyle goldCoinBlackStyle = TextStyle(
    color: Colors.black,
    fontSize: 20.0,
    fontWeight: FontWeight.bold,
    fontFamily: "LexendDeca",
  );

  static const TextStyle greyStyle = TextStyle(
    fontSize: 40.0,
    color: Colors.grey,
    fontFamily: "LexendDeca",
  );

  static const TextStyle whiteStyle = TextStyle(
    fontSize: 40.0,
    color: Colors.white,
    fontFamily: "LexendDeca",
  );

  static const TextStyle blueStyle = TextStyle(
    fontSize: 40.0,
    color: Color(0xff404040),
    fontFamily: "LexendDeca",
  );

  static const TextStyle boldStyle = TextStyle(
    fontSize: 50.0,
    color: Colors.black,
    fontFamily: "LexendDeca",
    fontWeight: FontWeight.bold,
  );

  static const TextStyle descriptionGreyStyle = TextStyle(
    color: Colors.grey,
    fontSize: 20.0,
    fontFamily: "LexendDeca",
  );

  static const TextStyle descriptionWhiteStyle = TextStyle(
    color: Colors.white,
    fontSize: 20.0,
    fontFamily: "LexendDeca",
  );

  static const TextStyle descriptionBlueStyle = TextStyle(
    color: Color(0xff404040),
    fontSize: 20.0,
    fontFamily: "LexendDeca",
  );

  void _navigateToHome(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LiquidSwipe(
        pages: [
          Container(
            color: const Color(0xffb6e4f8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Colors.transparent,
                            backgroundImage: AssetImage("assets/logo1.png"),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 8.0),
                            child: Text(
                              "DrowsyGuard",
                              style: goldCoinBlackStyle,
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () => _navigateToHome(context),
                        child: Text("Skip", style: goldCoinBlackStyle),
                      ),
                    ],
                  ),
                ),
                Center(
                  child: Lottie.asset(
                    "assets/lottie/face-scan.json",
                    width: 300,
                    fit: BoxFit.fill,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text("Drowsiness", style: greyStyle),
                      Text("Detection", style: boldStyle),
                      const SizedBox(height: 20.0),
                      Text(
                        "With our real time\n"
                        "trained model, we detect\n"
                        "drowsiness levels",
                        style: descriptionGreyStyle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      
          Container(
            color: Colors.amber,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Colors.transparent,
                            backgroundImage: AssetImage("assets/logo1.png"),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 8.0),
                            child: Text(
                              "DrowsyGuard",
                              style: goldCoinWhiteStyle,
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () => _navigateToHome(context),
                        child: Text("Get Started", style: goldCoinBlackStyle),
                      ),
                    ],
                  ),
                ),
                Lottie.asset("assets/lottie/drive.json"),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text("Safe", style: whiteStyle),
                      Text("Driving", style: boldStyle),
                      const SizedBox(height: 20.0),
                      Text(
                        "So, a step towards\n"
                        "safe driving?\n"
                        "",
                        style: descriptionWhiteStyle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        enableLoop: true,
        fullTransitionValue: 300,
        slideIconWidget: const Icon(
          Icons.arrow_back_ios,
          color: Color.fromARGB(255, 7, 7, 7),
        ),
        waveType: WaveType.liquidReveal,
        positionSlideIcon: 0.5,
        onPageChangeCallback: (int page) {
          // Optional: You can add logic here if you want to do something on page change
        },
      ),
    );
  }
}

// void main() => runApp(const MyApp());
