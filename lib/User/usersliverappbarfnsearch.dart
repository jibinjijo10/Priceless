 import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:smartpricetracker/User/usertextfieldbuilder.dart';



Widget silverappbarfnsearch(String text, 
double height,
 double width,
 TextEditingController search,
 BuildContext context ,String userId,
 {Icon? icon}) {
  return SliverAppBar(
    backgroundColor: Colors.deepPurple[200],
    pinned: true,
    floating: false,
    

    // FIXED SEARCH BAR HERE
    bottom: PreferredSize(
      preferredSize: Size.fromHeight(height * 0.06),
      child: Padding(
        padding:  EdgeInsets.only(top:height*0.01,
        bottom: height*0.01,
        left: width*0.08,
        right: width*0.08
        ),
        child: textfieldbuilder(
              height,
              width,
              "Search",
              Icon(Icons.shopping_bag_outlined),
              1,
              search,context,userId
            ),
      ),
    ),

    title: Text(text),

    actions: [
      if (icon != null)
        IconButton(
          onPressed: () {},
          icon: icon!,
        ),
    ],
  );
}