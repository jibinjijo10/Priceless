import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

void main() {
  runApp(const MyApp());
}

// --------------------------------------------------
// MODEL CLASS (test + Rating)
// --------------------------------------------------
class test {
  int? id;
  String? title;
  double? price;
  String? description;
  String? category;
  String? image;
  Rating? rating;

  test(
      {this.id,
      this.title,
      this.price,
      this.description,
      this.category,
      this.image,
      this.rating});

  test.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    title = json['title'];
    price = json['price'].toDouble(); // make sure it's double
    description = json['description'];
    category = json['category'];
    image = json['image'];
    rating = json['rating'] != null ? Rating.fromJson(json['rating']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['id'] = id;
    data['title'] = title;
    data['price'] = price;
    data['description'] = description;
    data['category'] = category;
    data['image'] = image;
    if (rating != null) {
      data['rating'] = rating!.toJson();
    }
    return data;
  }
}

class Rating {
  double? rate;
  int? count;

  Rating({this.rate, this.count});

  Rating.fromJson(Map<String, dynamic> json) {
    rate = json['rate'].toDouble();
    count = json['count'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    data['rate'] = rate;
    data['count'] = count;
    return data;
  }
}

// --------------------------------------------------
// API FUNCTION
// --------------------------------------------------
Future<List<test>> getData() async {
  Dio dio = Dio();

  final response = await dio.get("https://fakestoreapi.com/products");

  List list = response.data;
  return list.map((e) => test.fromJson(e)).toList();
}

// --------------------------------------------------
// MAIN APP
// --------------------------------------------------
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const ProductScreen(),
    );
  }
}

// --------------------------------------------------
// PRODUCT SCREEN (UI)
// --------------------------------------------------
class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  List<test> products = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  void fetchProducts() async {
    products = await getData();

    // print each product
    for (var p in products) {
      print("ID: ${p.id}");
      print("Title: ${p.title}");
      print("Category: ${p.category}");
      print("Price: ₹${p.price}");
      print("Rating: ${p.rating?.rate} ⭐");
      print("-----------------------------");
    }

    setState(() {
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Products")),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : GridView.builder(
              itemCount: products.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisExtent: 260,
              ),
              itemBuilder: (context, index) {
                final p = products[index];

                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      // PRODUCT IMAGE
                      Image.network(
                        p.image!,
                        height: 120,
                        fit: BoxFit.contain,
                      ),

                      const SizedBox(height: 8),

                      // TITLE
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          p.title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),

                      // PRICE
                      Text(
                        "₹${p.price}",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      // RATING
                      Text(
                        "⭐ ${p.rating?.rate ?? 0}",
                        style: const TextStyle(
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}