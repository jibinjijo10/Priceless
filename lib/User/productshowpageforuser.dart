import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:smartpricetracker/User/deliverydetailspageindividual.dart';
import 'package:smartpricetracker/flushbar.dart';

class productshowpage extends StatefulWidget {
  final String image;
  final String name;
  final String description;
  final String userId;
  final String shopId;
  final String productId;
  const productshowpage({
    super.key,
    required this.image,
    required this.name,
    required this.description,
    required this.userId,
    required this.shopId,
    required this.productId,
  });

  @override
  State<productshowpage> createState() => _productshowpageState();
}

class _productshowpageState extends State<productshowpage> {
  int total = 0;
  int totalprice = 0;
  int price = 10000;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchProductPrice(); 
  }

  //---Fech Price From Firebase---
  Future<void> fetchProductPrice() async {
    final firestore = FirebaseFirestore.instance;

    try {
      final doc = await firestore
          .collection("shops")
          .doc(widget.shopId)
          .collection("products")
          .doc(widget.productId)
          .get();

      if (doc.exists) {
        setState(() {
          price = int.tryParse(doc.data()?["price"].toString() ?? "0") ?? 0;
          totalprice = price * total;
        });
      }
    } catch (e) {
      print("❌ Error fetching price: $e");
    }
  }

  //---Buy Product ---
  void totalpricefn() {
    setState(() {
      totalprice = price * total;
    });
  }

  @override
  Widget build(BuildContext context) {
    MediaQueryData size = MediaQuery.of(context);
    double height = size.size.height;
    double width = size.size.width;

    return Scaffold(
      body: Container(
        child: Stack(children: [
          Padding(
            padding: EdgeInsets.only(
                top: height * 0.08, bottom: height * 0.7),
            child: Container(
                width: width,
                child: Image.network(widget.image),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                )),
          ),

          //---Background of Listview---
          Padding(
            padding: EdgeInsets.only(
                top: height * 0.32, bottom: height * 0.18),
            child: Container(
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(height * 0.05),
                    topRight: Radius.circular(height * 0.05)),
                child: ListView.separated(
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Container(
                            child: Center(
                                child: Text(
                          widget.name,
                          style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple),
                        )));
                      } else if (index == 1) {
                        return Padding(
                          padding: EdgeInsets.only(
                              left: width * 0.06, right: width * 0.06),
                          child: Container(
                              child: Center(
                                  child: Stack(
                                children: [
                                  Container(
                                    child: Text(
                                      "Description",
                                      style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.deepPurple[400]),
                                    ),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.only(
                                        top: height * 0.05),
                                    child: Text(widget.description),
                                  )
                                ],
                              )),
                              width: width * 0.1,
                              color: Colors.transparent),
                        );
                      }

                      return Container(
                        height: 50,
                        color: Colors.deepPurple[100],
                        child: Center(child: Text("Item ")),
                      );
                    },
                    separatorBuilder: (context, index) {
                      return SizedBox(height: 10);
                    },
                    itemCount: 2),
              ),
              decoration: BoxDecoration(
                color: Colors.deepPurple[100],
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(height * 0.05),
                    topRight: Radius.circular(height * 0.05)),
              ),
            ),
          ),

          //---Background of plus minus
          Padding(
            padding: EdgeInsets.only(
              top: height * 0.81,
            ),
            child: Container(
              color: Colors.deepPurple[100],
            ),
          ),

          //---The Bottom with Buy---
          Padding(
            padding: EdgeInsets.only(
              top: height * 0.8,
            ),

            //---The plusminus---
            child: Container(
              child: Stack(
                children: [
                  Positioned( // Using Positioned for better control in Stack
                    top: height * 0.05, 
                    left: width * 0.15, // Adjusted left padding
                    child: Row( // Row to hold Quantity Selector, Space, and Price
                      children: [
                        // 1. Quantity Selector (Dynamic Width)
                        Container(
                          height: height * 0.05,
                          constraints: BoxConstraints(minWidth: width * 0.26),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(height * 0.03),
                            color: const Color.fromARGB(255, 163, 137, 212),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min, 
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    total++;
                                    totalpricefn();
                                  });
                                },
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Icon(Icons.add, color: Colors.deepPurple),
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 5),
                                child: Text(
                                  "$total",
                                  style: TextStyle(
                                      color: Colors.black,
                                      fontSize: height * 0.03, 
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    if (total > 0) {
                                      total--;
                                      totalpricefn();
                                    }
                                  });
                                },
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Icon(Icons.remove, color: Colors.deepPurple[400]),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ⭐ 2. SPACER (Gap between Quantity & Price)
                        SizedBox(width: width * 0.04), // 4% width gap

                        // 3. Total Price Display
                        Container(
                          constraints: BoxConstraints(
                            minWidth: width * 0.26, 
                          ),
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          height: height * 0.05,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(height * 0.03),
                            color: const Color.fromARGB(255, 163, 137, 212),
                          ),
                          child: Center(
                            widthFactor: 1.0, 
                            child: Text(
                              "$totalprice",
                              style: TextStyle(
                                  color: Colors.black,
                                  fontSize: height * 0.03,
                                  fontWeight: FontWeight.w400),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Buy Button
                  Padding(
                    padding: EdgeInsetsGeometry.only(
                        top: height * 0.12, left: width * 0.26),
                    child: isLoading
                        ? Container(
                            child: Padding(
                            padding: EdgeInsets.only(
                                top: height * 0.01, left: width * 0.245),
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 5,
                            ),
                          ))
                        : GestureDetector(
                            onTap: () async {
                              if (total <= 0) {
                                showAwesomeFlushbar(
                                    context, "Enter Details", "Select Quantity");
                                return;
                              }

                              if (isLoading) return;
                              setState(() => isLoading = true);

                              // 🔍 CHECK STOCK BEFORE PROCEEDING
                              final firestore = FirebaseFirestore.instance;
                              final productSnapshot = await firestore
                                  .collection("shops")
                                  .doc(widget.shopId)
                                  .collection("products")
                                  .doc(widget.productId)
                                  .get();

                              int availableQty =
                                  productSnapshot["quantity"] ?? 0;

                              if (availableQty < total) {
                                setState(() => isLoading = false);

                                showAwesomeFlushbar(
                                  context,
                                  "Insufficient Stock",
                                  "Only $availableQty items available!",
                                );

                                return; // ❌ STOP — DO NOT PROCEED
                              }

                              // 🟢 STOCK OK → NAVIGATE TO DELIVERY DETAILS PAGE
                              setState(() => isLoading = false);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DeliveryDetailsPage(
                                    userId: widget.userId,
                                    shopId: widget.shopId,
                                    productId: widget.productId,
                                    productName: widget.name,
                                    productImage: widget.image,
                                    quantity: total,
                                    itemTotal: totalprice,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              child: Center(
                                  child: Text(
                                "Buy Now",
                                style: TextStyle(
                                    fontSize: height * 0.02,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.deepPurple[100]),
                              )),
                              height: height * 0.05,
                              width: width * 0.5,
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(height * 0.03),
                                color: Colors.deepPurple[600],
                              ),
                            ),
                          ),
                  ),
                ],
              ),
              width: width,
              height: height * 0.3,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(44),
                  topRight: Radius.circular(44),
                ),
                color: Colors.deepPurple[200],
              ),
            ),
          ),
          //---Back Button---
          GestureDetector(
              onTap: () {
                Navigator.pop(context, true);
              },
              child: Padding(
                padding: EdgeInsets.only(
                    top: height * 0.07, left: width * 0.02),
                child: Icon(Icons.arrow_back_ios_new),
              )),
        ]),
      ),
    );
  }
}