import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:smartpricetracker/sucess_flushbar.dart';

class RegNew extends StatefulWidget {
  const RegNew({super.key});

  @override
  State<RegNew> createState() => _RegNewState();
}

class _RegNewState extends State<RegNew> {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Container(
          child: GestureDetector(
            
            child: Text("hi")),
        ),
      )
    );
}
}