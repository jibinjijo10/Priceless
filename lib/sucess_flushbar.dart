import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';

void showAwesomeFlushbarsucess(
    BuildContext context, String title, String message) {
  Flushbar(
    // Title
    title: title,

    // Message with controlled height
    messageText: SizedBox(
      height: 18, // 🔥 reduces height
      width: MediaQuery.of(context).size.width * 0.55,
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 13, // smaller text
        ),
      ),
    ),

    // Icon (reduced size)
    icon: const Icon(
      Icons.verified_rounded,
      size: 26,     // 🔥 smaller icon
      color: Colors.white,
    ),

    // WIDTH control
    margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),

    // HEIGHT control
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),

    flushbarStyle: FlushbarStyle.FLOATING,
    flushbarPosition: FlushbarPosition.BOTTOM,
    borderRadius: BorderRadius.circular(18),

    backgroundGradient: const LinearGradient(
      colors: [
        Colors.green,
        Colors.green,
        Colors.green,
        Colors.green,
      ],
      stops: [0.0, 0.01, 0.12, 1.0],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    ),

    boxShadows: const [
      BoxShadow(
        color: Colors.black26,
        blurRadius: 8,
        offset: Offset(0, 2),
      ),
    ],

    isDismissible: true,

    // Animation
    duration: const Duration(seconds: 2),
    animationDuration: const Duration(milliseconds: 600),
    forwardAnimationCurve: Curves.easeOutBack,
    reverseAnimationCurve: Curves.easeInCirc,

    titleColor: Colors.white,
    titleSize: 16, // smaller title

    shouldIconPulse: false,

    mainButton: TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text(
        "OK",
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  ).show(context);
}