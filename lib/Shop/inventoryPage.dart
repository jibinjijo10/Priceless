import 'dart:io';
import 'dart:convert'; // For utf8 encoding
import 'package:crypto/crypto.dart'; // For SHA-1 signature
import 'package:dio/dio.dart'; // ✅ Using Dio
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:smartpricetracker/Shop/Sliverappbarshop.dart';
import 'package:smartpricetracker/Shop/addproductshop.dart';
import 'package:smartpricetracker/Shop/editproduct.dart';
import 'package:smartpricetracker/Shop/inventorytextfield.dart';

Widget inventorypage(
  double height,
  double width,
  TextEditingController inventorysearch,
  List<Map<String, dynamic>> searchedproducts,
  Function(String) onSearch,
  String shopid,
  GlobalKey<FormState> formKey,
  TextEditingController namecontroller,
  TextEditingController product_price,
  TextEditingController category,
  TextEditingController description,
  File? pickedimage,
  bool haveimage,
  String uploadPreset,
  String cloudName,
  Future<void> Function() pickimage,
  String? Imageurl,
  bool isUploading,
  Function(bool) setUploading,
  Function pickedimagenuller,
  String? editingOldImageUrl,
  Future<void> Function() refreshInventory,
  TextEditingController quantity,
) {
  bool isproductshown = searchedproducts.isNotEmpty;

  return CustomScrollView(
    slivers: [
      silverappbarfn("Inventory", height),
      SliverToBoxAdapter(child: SizedBox(height: height * 0.03)),

      /// SEARCH BAR WITH GLOW
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: width * 0.03),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15), 
              boxShadow: [
                BoxShadow(
                  color: Colors.deepPurpleAccent.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 1,
                  offset: Offset(0, 0),
                ),
              ],
            ),
            child: textfieldbuilderforinventory1(
              height,
              width,
              "Search for your product",
              Icon(Icons.search),
              1,
              inventorysearch,
              (value) => onSearch(value),
            ),
          ),
        ),
      ),

      /// PRODUCT GRID
      isproductshown
          ? SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: height * 0.01),
                child: Container(
                  height: height * 0.77,
                  child: GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      mainAxisExtent: height * 0.30,
                      crossAxisCount: 2,
                      crossAxisSpacing: height * 0.01,
                      mainAxisSpacing: width * 0.025,
                    ),
                    itemCount: searchedproducts.length,
                    itemBuilder: (context, index) {
                      final product = searchedproducts[index];

                      return Padding(
                        padding: EdgeInsets.symmetric(horizontal: height * 0.01),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(height * 0.02),
                            color: Colors.white,
                            // ✨ CARD GLOW EFFECT ✨
                            boxShadow: [
                              BoxShadow(
                                color: Colors.deepPurpleAccent.withOpacity(0.25),
                                blurRadius: 15,
                                spreadRadius: 2,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              /// PRODUCT IMAGE
                              Padding(
                                padding: EdgeInsets.only(top: height * 0.001),
                                child: Container(
                                  height: height * 0.17,
                                  width: width * 0.42,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(height * 0.01),
                                    child: Image.network(product["imageUrl"]),
                                  ),
                                ),
                              ),

                              /// PRODUCT NAME
                              Positioned(
                                top: height * 0.18,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: SizedBox(
                                    width: width * 0.42,
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 20),
                                        child: Text(
                                          product["name"],
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: height * 0.015,
                                            fontWeight: FontWeight.w700,
                                            fontFamily: "Montserrat",
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              /// PRICE
                              Positioned(
                                top: height * 0.21,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: Text(
                                    "₹ ${product["price"]}",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: height * 0.019,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: "Montserrat",
                                    ),
                                  ),
                                ),
                              ),

                              /// EDIT + DELETE BUTTONS
                              Positioned(
                                top: height * 0.25,
                                left: width * 0.02,
                                right: width * 0.02,
                                child: Row(
                                  children: [
                                    /// EDIT BUTTON
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          editingOldImageUrl = product["imageUrl"] ?? "";

                                          final editName = TextEditingController(text: product["name"] ?? "");
                                          final editPrice = TextEditingController(text: product["price"].toString());
                                          final editCategory = TextEditingController(text: product["category"] ?? "");
                                          final editDescription = TextEditingController(text: product["description"] ?? "");
                                          final editQuantity = TextEditingController(text: product["quantity"]?.toString() ?? "");

                                          pickedimage = null;

                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => Scaffold(
                                                body: EditProductPage(
                                                  height: height,
                                                  width: width,
                                                  formKey: GlobalKey<FormState>(),
                                                  name: editName,
                                                  price: editPrice,
                                                  category: editCategory,
                                                  description: editDescription,
                                                  quantity: editQuantity,
                                                  shopId: shopid,
                                                  productId: product["productId"],
                                                  oldImageUrl: product["imageUrl"],
                                                  isUploading: isUploading,
                                                  setUploading: setUploading,
                                                  resetImagePicker: pickedimagenuller,
                                                ),
                                              ),
                                            ),
                                          ).then((_) async {
                                            await refreshInventory();
                                            editName.dispose();
                                            editPrice.dispose();
                                            editCategory.dispose();
                                            editDescription.dispose();
                                            editQuantity.dispose();
                                            pickedimagenuller();
                                          });
                                        },
                                        child: Container(
                                          height: height * 0.04,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(height * 0.02),
                                            color: const Color.fromARGB(255, 157, 132, 200),
                                            // ✨ BUTTON GLOW ✨
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.purple.withOpacity(0.5),
                                                blurRadius: 10,
                                                spreadRadius: 1,
                                              )
                                            ],
                                          ),
                                          child: Center(
                                            child: Text(
                                              "Edit",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    SizedBox(width: width * 0.02),

                                    /// ---------------------------------------------------
                                    /// DELETE BUTTON (Updated with Dio Logic)
                                    /// ---------------------------------------------------
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          showDialog(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: Text("Delete Product"),
                                              content: Text("Are you sure you want to delete this product? This cannot be undone."),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.of(ctx).pop(),
                                                  child: Text("Cancel"),
                                                ),
                                                TextButton(
                                                  onPressed: () async {
                                                    Navigator.of(ctx).pop(); // Close dialog
                                                    setUploading(true); // Show loading

                                                    await deleteProduct(
                                                      shopid,
                                                      product["productId"],
                                                      product["imageUrl"],
                                                      cloudName,
                                                    );

                                                    await refreshInventory();
                                                    setUploading(false); // Stop loading
                                                  },
                                                  child: Text("Delete", style: TextStyle(color: Colors.red)),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                        child: Container(
                                          height: height * 0.04,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(height * 0.02),
                                            color: Colors.deepPurple,
                                            // ✨ BUTTON GLOW ✨
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.deepPurple.withOpacity(0.6),
                                                blurRadius: 12,
                                                spreadRadius: 1,
                                              )
                                            ],
                                          ),
                                          child: Center(
                                            child: Text(
                                              "Delete",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            )
          : SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(height * 0.1),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    // ✨ NO PRODUCT GLOW ✨
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepPurpleAccent.withOpacity(0.2),
                        blurRadius: 50,
                        spreadRadius: 10,
                      )
                    ],
                  ),
                  child: Center(child: Image.asset("assets/no product.png")),
                ),
              ),
            ),
    ],
  );
}

// -----------------------------------------------------------------------------
// HELPER FUNCTIONS FOR DELETION (Using Dio)
// -----------------------------------------------------------------------------

Future<void> deleteProduct(String shopId, String productId, String imageUrl, String cloudName) async {
  try {
    // 1. Delete from Cloudinary
    if (imageUrl.isNotEmpty) {
      await deleteImageFromCloudinary(imageUrl, cloudName);
    }

    // 2. Delete from Firestore
    await FirebaseFirestore.instance
        .collection("shops")
        .doc(shopId)
        .collection("products")
        .doc(productId)
        .delete();

    print("✅ Product Deleted Successfully");
  } catch (e) {
    print("🔥 Error Deleting Product: $e");
  }
}

Future<void> deleteImageFromCloudinary(String imageUrl, String cloudName) async {
  // ⚠️ REPLACE THESE WITH YOUR ACTUAL KEYS FROM CLOUDINARY DASHBOARD ⚠️
  const String apiKey = "874231622718474"; 
  const String apiSecret = "GbLyLg8EHBK0S5zQsWIs1P63euY"; 

  try {
    // 1. Extract Public ID from URL
    Uri uri = Uri.parse(imageUrl);
    List<String> segments = uri.pathSegments;
    int uploadIndex = segments.indexOf('upload');
    
    if (uploadIndex != -1 && uploadIndex + 2 < segments.length) {
      // +1 is version, +2 starts the public id
      String publicIdWithExtension = segments.sublist(uploadIndex + 2).join('/');
      String publicId = publicIdWithExtension.split('.').first;

      // 2. Generate Timestamp & Signature
      String timestamp = (DateTime.now().millisecondsSinceEpoch / 1000).round().toString();
      
      // Signature = public_id + timestamp + api_secret (Sorted alphabetically)
      String signatureString = "public_id=$publicId&timestamp=$timestamp$apiSecret";
      var bytes = utf8.encode(signatureString);
      var digest = sha1.convert(bytes);
      String signature = digest.toString();

      // 3. Make API Call using Dio
      Dio dio = Dio();
      
      FormData formData = FormData.fromMap({
        "public_id": publicId,
        "api_key": apiKey,
        "timestamp": timestamp,
        "signature": signature,
      });

      try {
        Response response = await dio.post(
          "https://api.cloudinary.com/v1_1/$cloudName/image/destroy",
          data: formData,
        );

        if (response.statusCode == 200) {
          print("🗑️ Image deleted from Cloudinary: ${response.data}");
        } else {
          print("⚠️ Cloudinary Delete Failed: ${response.data}");
        }
      } catch (dioError) {
         print("🔥 Dio Error: $dioError");
      }
    }
  } catch (e) {
    print("🔥 General Error: $e");
  }
}