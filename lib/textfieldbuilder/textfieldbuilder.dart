import 'package:flutter/material.dart';
import 'package:smartpricetracker/Shop/shoppage.dart';

Widget textfieldbuilder(
      double height,double width,
      String productname, Icon icon,
      int maxlines,TextEditingController controller
     ) {
      return TextFormField(
        controller: controller,
        maxLines: maxlines,
        
        decoration: InputDecoration(
          
          prefixIcon: icon,
          fillColor: Colors.deepPurple[100],
          filled: true,
          labelText: productname,
          focusColor: Colors.amber,
         focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: Colors.deepPurple,
            width: height*.002
          ),
          
          borderRadius: BorderRadius.circular(height*0.02)
         ),
         enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: const Color.fromARGB(255, 134, 107, 181),
            width: height*.002
          ),
           borderRadius: BorderRadius.circular(height*0.02)
         )
        ),
        validator: (value){
          if(value==null|| value.trim().isEmpty){
           return "$productname cannot be empty";
          }
        },
        
      );

    }