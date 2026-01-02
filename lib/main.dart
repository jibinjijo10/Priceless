import 'dart:async'; // Required for Timer
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart'; // Import Lottie package

// Your existing imports
import 'package:smartpricetracker/User/productshowpageforuser.dart';
import 'package:smartpricetracker/prelogin&Regpage.dart';
import 'package:smartpricetracker/Shop/shoppage.dart';  
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartpricetracker/User/userpageforpriceley.dart';
import 'package:smartpricetracker/User/usersearchpages.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Priceley',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 37, 3, 104),
        ),
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToNextScreen();
  }

  _navigateToNextScreen() async {
    // Wait for animation duration
    await Future.delayed(const Duration(seconds: 8));

    if (!mounted) return;

    // ⭐ SMOOTH FADE TRANSITION
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        // Duration of the fade
        transitionDuration: const Duration(milliseconds: 1000), 
        pageBuilder: (context, animation, secondaryAnimation) => prelogReg(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Controls the fade curve
          var curve = Curves.easeInOut; 
          var tween = Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: curve));
          
          return FadeTransition(
            opacity: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Lottie.asset(
          "assets/animation-2.json",
          
          
        ),
      ),
    );
  }
}