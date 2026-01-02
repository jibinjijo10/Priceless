import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:smartpricetracker/Shop/Sliverappbarshop.dart';
import 'package:smartpricetracker/textfieldbuilder/textfieldbuilder.dart';
import 'package:smartpricetracker/uploadimage.dart';

Widget addproduct(
  double height,
  double width,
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
  String shopid,
  bool isUploading,
  Function(bool) setUploading,
  Function pickedimagenuller,
  TextEditingController quantity,
) {
  // Shared Glow Style for TextFields
  final BoxDecoration glowingFieldDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(15),
    boxShadow: [
      BoxShadow(
        color: Colors.deepPurpleAccent.withOpacity(0.15), // Soft glow
        blurRadius: 15,
        spreadRadius: 2,
        offset: Offset(0, 4),
      ),
    ],
  );

  return CustomScrollView(
    slivers: [
      silverappbarfn("Add New Product", height),

      SliverToBoxAdapter(
        child: Form(
          key: formKey,
          child: Padding(
            padding: EdgeInsets.all(height * 0.0131),
            child: Column(
              children: [
                // -------------------------------------------------------
                // TOP IMAGE (With Glow)
                // -------------------------------------------------------
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepPurpleAccent.withOpacity(0.2),
                        blurRadius: 30,
                        spreadRadius: 10,
                        offset: Offset(0, 0),
                      )
                    ],
                  ),
                  child: Image.asset("assets/add product copy.png"),
                ),

                // -------------------------------------------------------
                // PRODUCT NAME (With Glow)
                // -------------------------------------------------------
                Padding(
                  padding: EdgeInsets.only(top: height * 0.02),
                  child: Container(
                    decoration: glowingFieldDecoration,
                    child: textfieldbuilder(
                      height,
                      width,
                      "Product Name",
                      Icon(Icons.shopping_bag_outlined),
                      1,
                      namecontroller,
                    ),
                  ),
                ),

                // -------------------------------------------------------
                // PRICE (With Glow)
                // -------------------------------------------------------
                Padding(
                  padding: EdgeInsets.only(top: height * 0.04),
                  child: Container(
                    decoration: glowingFieldDecoration,
                    child: textfieldbuilder(
                      height,
                      width,
                      "Product Price",
                      Icon(Icons.currency_rupee),
                      1,
                      product_price,
                    ),
                  ),
                ),

                // -------------------------------------------------------
                // CATEGORY (With Glow)
                // -------------------------------------------------------
                Padding(
                  padding: EdgeInsets.only(top: height * 0.039),
                  child: Container(
                    decoration: glowingFieldDecoration,
                    child: textfieldbuilder(
                      height,
                      width,
                      "Category",
                      Icon(Icons.category_outlined),
                      1,
                      category,
                    ),
                  ),
                ),

                // -------------------------------------------------------
                // DESCRIPTION (With Glow)
                // -------------------------------------------------------
                Padding(
                  padding: EdgeInsets.only(top: height * 0.041),
                  child: Container(
                    decoration: glowingFieldDecoration,
                    child: textfieldbuilder(
                      height,
                      width,
                      "Description",
                      Icon(Icons.description_outlined),
                      3,
                      description,
                    ),
                  ),
                ),

                // -------------------------------------------------------
                // QUANTITY (With Glow)
                // -------------------------------------------------------
                Padding(
                  padding: EdgeInsets.only(top: height * 0.039),
                  child: Container(
                    decoration: glowingFieldDecoration,
                    child: textfieldbuilder(
                      height,
                      width,
                      "Quantity",
                      Icon(Icons.numbers),
                      1,
                      quantity,
                    ),
                  ),
                ),

                SizedBox(height: height * 0.04),

                // ---------------------------------------------------------
                // IMAGE UPLOAD SECTION (With Full Glow)
                // ---------------------------------------------------------
                haveimage
                    ? Stack(
                        children: [
                          GestureDetector(
                            onTap: pickimage,
                            child: Container(
                              height: height * 0.23,
                              width: width * 0.94,
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(height * 0.02),
                                border: Border.all(
                                  color: Colors.deepPurpleAccent,
                                  width: height * 0.003,
                                ),
                                color: Colors.deepPurple[100],
                                // ✨ GLOWING EFFECT ✨
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.deepPurpleAccent
                                        .withOpacity(0.4),
                                    spreadRadius: 3,
                                    blurRadius: 15,
                                    offset: Offset(0, 0),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(height * 0.017),
                                child: Image.file(
                                  pickedimage!,
                                  fit: BoxFit.cover, // Ensures image fills box
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () {
                                pickedimagenuller();
                              },
                              child: Container(
                                padding: EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.9),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    )
                                  ],
                                ),
                                child: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : GestureDetector(
                        onTap: pickimage,
                        child: Container(
                          height: height * 0.23,
                          width: width * 0.94,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(height * 0.02),
                            border: Border.all(
                              color: const Color.fromARGB(255, 46, 10, 145),
                              width: height * 0.003,
                            ),
                            color: Colors.deepPurple[100],
                            // ✨ GLOWING EFFECT ✨
                            boxShadow: [
                              BoxShadow(
                                color: Colors.deepPurpleAccent.withOpacity(0.4),
                                spreadRadius: 3,
                                blurRadius: 15,
                                offset: Offset(0, 0),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: height * 0.07,
                                color: Colors.deepPurpleAccent[200],
                              ),
                              SizedBox(height: 10),
                              Text(
                                "Tap to upload product image",
                                style: TextStyle(
                                  color: Colors.deepPurple[800],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                SizedBox(height: height * 0.04),

                // ---------------------------------------------------------
                // ADD PRODUCT BUTTON (With Full Glow)
                // ---------------------------------------------------------
                Padding(
                  padding: EdgeInsets.only(top: height * 0.001),
                  child: GestureDetector(
                    onTap: isUploading
                        ? null
                        : () async {
                            setUploading(true);

                            await uploadProduct(
                              formKey,
                              pickedimage,
                              Imageurl,
                              uploadPreset,
                              namecontroller,
                              product_price,
                              category,
                              description,
                              quantity,
                              cloudName,
                              shopid,
                              pickedimagenuller,
                            );

                            setUploading(false);
                          },
                    child: Container(
                      height: height * 0.1,
                      width: width * 0.7,
                      decoration: BoxDecoration(
                        // ✨ FULL GLOWING EFFECT ✨
                        boxShadow: [
                          BoxShadow(
                            color: Colors.deepPurpleAccent.withOpacity(0.6),
                            blurRadius: 20,
                            spreadRadius: 2,
                            offset: Offset(0, 0),
                          ),
                          BoxShadow(
                            color: Colors.deepPurpleAccent.withOpacity(0.3),
                            blurRadius: 40,
                            spreadRadius: 6,
                            offset: Offset(0, 0),
                          ),
                        ],
                        borderRadius: BorderRadius.circular(height * 0.03),
                        color: Colors.deepPurpleAccent[200],
                      ),
                      child: Center(
                        child: Text(
                          "Add Product",
                          style: TextStyle(
                            fontSize: 22,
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
        ),
      ),
    ],
  );
}

// -----------------------------------------------------------------------------
// UPLOAD FUNCTION
// -----------------------------------------------------------------------------

Future<void> uploadProduct(
  GlobalKey<FormState> formKey,
  File? pickedImage,
  String? imageUrl,
  String uploadPreset,
  TextEditingController nameController,
  TextEditingController priceController,
  TextEditingController categoryController,
  TextEditingController descriptionController,
  TextEditingController quantityController,
  String cloudName,
  String shopId,
  Function pickedimagenuller,
) async {
  if (!formKey.currentState!.validate()) return;
  if (pickedImage == null) {
    print("❌ Please upload an image.");
    return;
  }

  try {
    final firestore = FirebaseFirestore.instance;

    // Upload image
    imageUrl = await uploadimage(pickedImage, uploadPreset, cloudName);

    final productRef = firestore
        .collection("shops")
        .doc(shopId)
        .collection("products")
        .doc();

    String productId = productRef.id;

    // Uploading product data including quantity
    await productRef.set({
      "productId": productId,
      "shopId": shopId,
      "name": nameController.text.trim(),
      "price": priceController.text.trim(),
      "category": categoryController.text.trim(),
      "description": descriptionController.text.trim(),
      "quantity": int.parse(quantityController.text.trim()),
      "imageUrl": imageUrl,
      "createdAt": DateTime.now(),
    });

    print("✅ Product added successfully: $productId");

    // Clear all fields
    nameController.clear();
    priceController.clear();
    categoryController.clear();
    descriptionController.clear();
    quantityController.clear();

    pickedimagenuller();
  } catch (e) {
    print("🔥 ERROR: $e");
  }
}