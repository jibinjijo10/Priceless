import 'package:flutter/material.dart';

Widget textfieldbuilderforinventory1(
  double height,
  double width,
  String productname,
  Icon icon,
  int maxlines,
  TextEditingController controller,
  Function(String) onSearch,
  
  
  
) {
  return TextFormField(
    
    controller: controller,
    maxLines: maxlines,
    onChanged: (value){
      onSearch(value);
    },
    
    decoration: InputDecoration(
      suffixIcon: icon,
      fillColor: Colors.deepPurple[100],
      filled: true,
      labelText: productname,
      focusColor: Colors.amber,
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: Colors.deepPurple,
          width: height * .002,
        ),
        borderRadius: BorderRadius.circular(height * 0.02),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: const Color.fromARGB(255, 134, 107, 181),
          width: height * .002,
        ),
        borderRadius: BorderRadius.circular(height * 0.02),
      ),
    ),
    validator: (value) {
      if (value == null || value.trim().isEmpty) {
        return "$productname cannot be empty";
      }
      return null; // ✅ Correct return when valid
    },
  );
}