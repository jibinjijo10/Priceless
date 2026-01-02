import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smartpricetracker/Shop/Sliverappbarshop.dart';
import 'package:smartpricetracker/sucess_flushbar.dart';
import 'package:smartpricetracker/textfieldbuilder/textfieldbuilder.dart';

const String cloudName = 'duufod0di';
const String uploadPreset = 'Priceless_flutter';
const String cloudinaryApiKey = '874231622718474';
const String cloudinaryApiSecret = 'GbLyLg8EHBK0S5zQsWIs1P63euY';

String extractPublicIdFromUrl(String imageUrl) {
  final uploadIndex = imageUrl.indexOf('/upload/');
  if (uploadIndex == -1) return imageUrl.split('/').last.split('.').first;

  final start = uploadIndex + '/upload/'.length;
  final end = imageUrl.lastIndexOf('.');
  return imageUrl.substring(start, end);
}

Future<void> deleteCloudinaryImage({required String publicId}) async {
  final timestamp = (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString();
  final signString = "public_id=$publicId&timestamp=$timestamp$cloudinaryApiSecret";
  final signature = sha1.convert(utf8.encode(signString)).toString();

  final url = "https://api.cloudinary.com/v1_1/$cloudName/image/destroy";
  final dio = Dio();

  final formData = FormData.fromMap({
    "public_id": publicId,
    "api_key": cloudinaryApiKey,
    "timestamp": timestamp,
    "signature": signature,
  });

  await dio.post(url, data: formData);
}

Future<String> uploadToCloudinary(File image) async {
  final dio = Dio();
  final url = "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

  final formData = FormData.fromMap({
    "file": await MultipartFile.fromFile(image.path),
    "upload_preset": uploadPreset,
  });

  final res = await dio.post(url, data: formData);
  return res.data["secure_url"];
}

class EditProductPage extends StatefulWidget {
  final double height;
  final double width;
  final GlobalKey<FormState> formKey;
  final TextEditingController name;
  final TextEditingController price;
  final TextEditingController category;
  final TextEditingController description;
  final TextEditingController quantity;
  final String shopId;
  final String productId;
  final String? oldImageUrl;
  final bool isUploading;
  final Function(bool) setUploading;
  final Function resetImagePicker;

  const EditProductPage({
    super.key,
    required this.height,
    required this.width,
    required this.formKey,
    required this.name,
    required this.price,
    required this.category,
    required this.description,
    required this.quantity,
    required this.shopId,
    required this.productId,
    required this.oldImageUrl,
    required this.isUploading,
    required this.setUploading,
    required this.resetImagePicker,
  });

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  File? localPickedImage;
  String? currentImageUrl;

  @override
  void initState() {
    super.initState();
    currentImageUrl = widget.oldImageUrl;
    fetchProductData();
  }

  Future<void> fetchProductData() async {
    final doc = await FirebaseFirestore.instance
        .collection("shops")
        .doc(widget.shopId)
        .collection("products")
        .doc(widget.productId)
        .get();

    if (doc.exists) {
      final data = doc.data()!;
      setState(() {
        widget.name.text = data["name"] ?? "";
        widget.price.text = data["price"]?.toString() ?? "";
        widget.category.text = data["category"] ?? "";
        widget.description.text = data["description"] ?? "";
        widget.quantity.text = data["quantity"]?.toString() ?? "0";
        currentImageUrl = data["imageUrl"];
      });
    }
  }

  Future<void> pickNewImage() async {
    final picker = ImagePicker();
    XFile? file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 100);

    if (file != null) {
      setState(() {
        localPickedImage = File(file.path);
      });
    }
  }

  // ⭐⭐⭐ FULL PRICE HISTORY ENABLED UPDATE FUNCTION ⭐⭐⭐
  Future<void> updateProduct() async {
    if (!widget.formKey.currentState!.validate()) return;

    widget.setUploading(true);
    String? finalUrl = currentImageUrl;

    final docRef = FirebaseFirestore.instance
        .collection("shops")
        .doc(widget.shopId)
        .collection("products")
        .doc(widget.productId);

    final oldDoc = await docRef.get();
    final oldPrice = oldDoc.data()?["price"]?.toString() ?? "";
    final newPrice = widget.price.text.trim();

    if (localPickedImage != null) {
      if (currentImageUrl != null && currentImageUrl!.isNotEmpty) {
        final publicId = extractPublicIdFromUrl(currentImageUrl!);
        await deleteCloudinaryImage(publicId: publicId);
      }
      finalUrl = await uploadToCloudinary(localPickedImage!);
    }

    if (localPickedImage == null && currentImageUrl == null) {
      finalUrl = null;
    }

    await docRef.update({
      "name": widget.name.text.trim(),
      "price": newPrice,
      "oldPrice": oldPrice,
      "category": widget.category.text.trim(),
      "description": widget.description.text.trim(),
      "quantity": int.tryParse(widget.quantity.text.trim()) ?? 0,
      "imageUrl": finalUrl ?? FieldValue.delete(),
      "updatedAt": Timestamp.now(),
    });

    if (oldPrice != newPrice) {
      await docRef.collection("previousPrices").add({
        "oldPrice": oldPrice,
        "newPrice": newPrice,
        "changedAt": Timestamp.now(),
      });
    }

    widget.resetImagePicker();
    widget.setUploading(false);
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final w = widget.width;

    // Common glow decoration
    final glowDecoration = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      boxShadow: [
        BoxShadow(
          color: Colors.deepPurpleAccent.withOpacity(0.15),
          blurRadius: 15,
          spreadRadius: 2,
          offset: const Offset(0, 4),
        ),
      ],
    );

    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            silverappbarfn("Edit Product", h),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(h * 0.02),
                child: Form(
                  key: widget.formKey,
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          Container(
                            height: h * 0.23,
                            width: w * 0.94,
                            decoration: BoxDecoration(
                              // Soft glowing border and shadow for image container
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: Colors.deepPurpleAccent.withOpacity(0.5), width: 1.5),
                              color: Colors.deepPurple[50],
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.deepPurpleAccent.withOpacity(0.25),
                                  blurRadius: 20,
                                  spreadRadius: 3,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13), // Match parent radius minus border width roughly
                              child: localPickedImage != null
                                  ? Image.file(localPickedImage!, fit: BoxFit.contain)
                                  : (currentImageUrl != null
                                      ? Image.network(currentImageUrl!, fit: BoxFit.contain)
                                      : Center(child: Icon(Icons.image_not_supported, size: 50, color: Colors.deepPurple[200]))),
                            ),
                          ),

                          // ⭐ UPDATED DELETE BUTTON WITH GLOW
                          if (currentImageUrl != null)
                            Positioned(
                              right: 10,
                              top: 10,
                              child: GestureDetector(
                                onTap: () async {
                                  final ok = await showDialog(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text("Delete Image?"),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
                                        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete")),
                                      ],
                                    ),
                                  );

                                  if (ok == true) {
                                    final docRef = FirebaseFirestore.instance
                                        .collection("shops")
                                        .doc(widget.shopId)
                                        .collection("products")
                                        .doc(widget.productId);

                                    final publicId = extractPublicIdFromUrl(currentImageUrl!);
                                    await deleteCloudinaryImage(publicId: publicId);

                                    await docRef.update({"imageUrl": FieldValue.delete()});

                                    setState(() {
                                      currentImageUrl = null;
                                      localPickedImage = null;
                                    });
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.red.withOpacity(0.5),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.delete, color: Colors.white, size: 20),
                                ),
                              ),
                            ),
                        ],
                      ),

                      SizedBox(height: h * 0.03),

                      GestureDetector(
                        onTap: pickNewImage,
                        child: const Text("Change Image",
                            style: TextStyle(fontSize: 18, color: Colors.deepPurple, fontWeight: FontWeight.w600)),
                      ),

                      SizedBox(height: h * 0.04),

                      // Applying glow to text fields by wrapping them
                      Container(
                        decoration: glowDecoration,
                        child: textfieldbuilder(h, w, "Product Name", const Icon(Icons.shopping_bag_outlined), 1, widget.name),
                      ),
                      SizedBox(height: h * 0.03),

                      Container(
                         decoration: glowDecoration,
                        child: textfieldbuilder(h, w, "Product Price", const Icon(Icons.currency_rupee), 1, widget.price),
                      ),
                      SizedBox(height: h * 0.03),

                      Container(
                         decoration: glowDecoration,
                        child: textfieldbuilder(h, w, "Category", const Icon(Icons.category), 1, widget.category),
                      ),
                      SizedBox(height: h * 0.03),

                      Container(
                         decoration: glowDecoration,
                        child: textfieldbuilder(h, w, "Description", const Icon(Icons.description_outlined), 3, widget.description),
                      ),
                      SizedBox(height: h * 0.03),

                      Container(
                         decoration: glowDecoration,
                        child: textfieldbuilder(h, w, "Quantity", const Icon(Icons.production_quantity_limits), 1, widget.quantity),
                      ),
                      SizedBox(height: h * 0.04),

                      GestureDetector(
                        onTap: widget.isUploading ? null : () async {
                          await updateProduct();
                          final ctx = context;
                          if (!ctx.mounted) return; // Check if context is valid
                          Navigator.pop(ctx);
                          Future.delayed(const Duration(milliseconds: 150), () {
                            if(ctx.mounted) showAwesomeFlushbarsucess(ctx, "Success", "Product Updated");
                          });
                        },
                        child: Container(
                          height: h * 0.1,
                          width: w * 0.7,
                          decoration: BoxDecoration(
                            color: Colors.deepPurpleAccent,
                            borderRadius: BorderRadius.circular(22),
                            // Added glow to the main action button as well for consistency
                            boxShadow: [
                                BoxShadow(
                                  color: Colors.deepPurpleAccent.withOpacity(0.4),
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                          ),
                          child: Center(
                            child: widget.isUploading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : const Text(
                                    "Update Changes",
                                    style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white),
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
        ),

        if (widget.isUploading)
          Container(
            color: Colors.black38,
            child: const Center(child: CircularProgressIndicator(color: Colors.white)),
          ),
      ],
    );
  }
}