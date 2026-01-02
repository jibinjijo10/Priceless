import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:smartpricetracker/User/usersearchpages.dart';
import 'package:smartpricetracker/flushbar.dart';


Widget textfieldbuilder(
      double height,double width,
      String productname, Icon icon,
      int maxlines,
      TextEditingController homesearch,
      BuildContext context,String uid
     ) {
      return TextFormField(
        controller: homesearch,
        maxLines: maxlines,
        
        decoration: InputDecoration(
          
          prefixIcon: icon,
          suffixIcon: GestureDetector(
            onTap: () {
              String query = homesearch.text.trim();
              if(query.isNotEmpty){
                Navigator.push(context, 
                MaterialPageRoute(builder: (context) =>userserchpageresultt(query:query,userId: uid,))
                );
              }
              if(query.isEmpty){
                showAwesomeFlushbar(context,"Error","Enter Details");
              }
             
            },
            child: Icon(Icons.search, color: Colors.deepPurpleAccent)),
          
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
