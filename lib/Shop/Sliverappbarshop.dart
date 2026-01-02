import 'package:flutter/material.dart';

Widget silverappbarfn(String text,height,{Icon? icon}){
      return SliverAppBar(
        backgroundColor: Colors.deepPurple[200],
        pinned: true, // AppBar stays at top while scrolling
        floating: false,
        expandedHeight: height * 0.07,
        
        flexibleSpace: FlexibleSpaceBar(
          title: Text("   $text"),
        ),
        actions: [
          if(icon != null)
           IconButton(onPressed: (){},
            icon: icon!
            ),
          
          
        ],
        
      );
    }