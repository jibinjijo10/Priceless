import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';

void showAwesomeFlushbar(
  BuildContext context,
  String title,
  String message,
) {
  Flushbar(
    title: title,

    // ⭐ Replace message with messageText so we can control height
    messageText: SizedBox(
      height: 20, // 🔥 controls the TOTAL height of message area
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 14,
        ),
      ),
    ),

    icon: const Icon(
      Icons.error_rounded,
      size: 26, // 🔥 reduce icon size too
      color: Colors.white,
    ),

    // 🌈 STYLE
    flushbarStyle: FlushbarStyle.FLOATING,
    flushbarPosition: FlushbarPosition.BOTTOM,
    borderRadius: BorderRadius.circular(18),

    // 🔥 make it narrower → looks smaller
    margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),

    // 🔥 reduce padding → directly controls height
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),

    backgroundGradient: const LinearGradient(
      colors: [
        Color.fromARGB(255, 186, 105, 93),
        Color.fromARGB(255, 186, 105, 93),
      ],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    ),

    boxShadows: const [
      BoxShadow(
        color: Colors.black26,
        offset: Offset(0, 2),
        blurRadius: 8,
      ),
    ],

    isDismissible: true,

    duration: const Duration(seconds: 3),
    animationDuration: const Duration(milliseconds: 600),
    forwardAnimationCurve: Curves.easeOutBack,
    reverseAnimationCurve: Curves.easeInCirc,

    titleColor: Colors.white,
    titleSize: 16,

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