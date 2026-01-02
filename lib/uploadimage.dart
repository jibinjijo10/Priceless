 import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

 Future<String?> uploadimage(File image,String uploadPreset,String cloudName) async{
      String url = "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

      try{
      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(image.path),
        "upload_preset":uploadPreset,
        "folder": "Images/Users_profile_photo"
      });

      Dio dio =Dio();
      Response response = await dio.post(url,data: formData);
       return response.data["secure_url"];
      }catch(e){
        print("Cloudinary Upload error: $e");
        return null;

      }
      
    }