import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:badges/badges.dart' as badges;
import 'package:fl_chart/fl_chart.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smartpricetracker/Shop/Sliverappbarshop.dart';
import 'package:smartpricetracker/Shop/addproductshop.dart';
import 'package:smartpricetracker/Shop/deliverypage.dart';
import 'package:smartpricetracker/Shop/inventoryPage.dart';
import 'package:smartpricetracker/Shop/inventorytextfield.dart';


import 'dart:io';

import 'package:smartpricetracker/Shop/profilepage.dart';
import 'package:smartpricetracker/Shop/orderpickup.dart';
import 'package:smartpricetracker/prelogin&Regpage.dart';
import 'package:smartpricetracker/textfieldbuilder/textfieldbuilder.dart';

class shoppage extends StatefulWidget {
  String shopID;
  shoppage({super.key, required this.shopID});

  @override
  State<shoppage> createState() => _shoppageState();
}

class _shoppageState extends State<shoppage> {
  bool isselected = false;
  int selecteindex = 0;
  bool haveimage = false;
  File? pickedimage;
  GlobalKey<FormState> formkey = GlobalKey<FormState>();
  String? Imageurl;
  final String cloudName = "duufod0di";
  final String uploadPreset = "Priceless_flutter";
  bool isUploading = false;
  String? shopName;

  //editproduct
  String? editingOldImageUrl; // store old url permanently during edit

  //inventory Page
  bool isProductShown = true;

  //--Controllers for addd Priduct----
  TextEditingController namecontroller = TextEditingController();
  TextEditingController product_price = TextEditingController();
  TextEditingController category = TextEditingController();
  TextEditingController description = TextEditingController();
  TextEditingController quantity = TextEditingController();

  //------Controllers for Profilepage-------
  TextEditingController storename = TextEditingController();
  TextEditingController location = TextEditingController();
  TextEditingController ownername = TextEditingController();
  TextEditingController gmail = TextEditingController();
  TextEditingController password = TextEditingController();
  TextEditingController preciseLocation = TextEditingController();
  late String shopid = widget.shopID;

  // ControllerforInventoryPage
  TextEditingController inventorysearch = TextEditingController();

  List<Map<String, dynamic>> inventoryProducts = [];
  List<Map<String, dynamic>> filteredProducts = [];

  //-------*****Logic Functions*****---------

  //------Image picker-----
  Future<void> pickimage() async {
    ImagePicker picker = ImagePicker();
    XFile? pickedfile =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 100);
    if (pickedfile != null) {
      setState(() {
        pickedimage = File(pickedfile.path);
        haveimage = !haveimage;
      });
    }
  }

  void pickedimagenuller() {
    setState(() {
      pickedimage = null;
      haveimage = false;
    });
  }

  Future<void> fetchShopName() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection("shops")
          .doc(widget.shopID)
          .get();

      if (snap.exists) {
        setState(() {
          // Use bracket notation safe access
          final data = snap.data();
          if (data != null && data.containsKey('shopInfo')) {
             shopName = data['shopInfo']['name']; // Assuming structure based on typical setup, adjusted fallback below
          } else if (data != null && data.containsKey('storeName')) {
             shopName = data['storeName'];
          } else {
             shopName = "Shop Owner";
          }
        });
      }
    } catch (e) {
      print("Error fetching shop name: $e");
    }
  }

  //---FetchProducts---
  Future<void> fetchProducts() async {
    QuerySnapshot snap = await FirebaseFirestore.instance
        .collection("shops")
        .doc(shopid)
        .collection("products")
        .get();

    inventoryProducts = snap.docs.map((doc) {
      return {
        "name": doc["name"],
        "price": doc["price"],
        "imageUrl": doc["imageUrl"],
        "shopId": doc["shopId"],
        "productId": doc["productId"],
        "category": doc["category"],
        "description": doc["description"]
      };
    }).toList();

    filteredProducts = List.from(inventoryProducts);

    setState(() {});
  }

  //Add Search Filter Logic
  void searchInventoryfn(String query) {
    if (query.trim().isEmpty) {
      filteredProducts = List.from(inventoryProducts);
    } else {
      filteredProducts = inventoryProducts.where((product) {
        return product["name"]
            .toString()
            .toLowerCase()
            .contains(query.toLowerCase());
      }).toList();
    }

    setState(() {});
  }

//homepagelogicfromfirebase

  DateTime get todayStart =>
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  /// 1. Total Revenue Today (Updated Logic)
  Future<double> getTotalRevenueToday() async {
    final snap = await FirebaseFirestore.instance
        .collection("shops")
        .doc(shopid)
        .collection("sales")
        .where("timestamp", isGreaterThanOrEqualTo: todayStart)
        .get();

    double total = 0;
    for (var doc in snap.docs) {
      final data = doc.data();
      String status = data['status'] ?? '';
      String mode = data['deliveryMode'] ?? '';

      // ⭐ LOGIC: Only count if Paid AND (Delivered OR PickupComplete)
      if (status == 'paid' &&
          (mode == 'pickupcomplete' || mode == 'delivered')) {
        total += (data["totalPrice"] as num).toDouble();
      }
    }
    return total;
  }

  /// 2. Total Orders Today (Updated Logic)
  Future<int> getTotalOrdersToday() async {
    final snap = await FirebaseFirestore.instance
        .collection("shops")
        .doc(shopid)
        .collection("sales")
        .where("timestamp", isGreaterThanOrEqualTo: todayStart)
        .get();

    int count = 0;
    for (var doc in snap.docs) {
      final data = doc.data();
      String status = data['status'] ?? '';
      String mode = data['deliveryMode'] ?? '';

      // ⭐ LOGIC: Only count if Paid AND (Delivered OR PickupComplete)
      if (status == 'paid' &&
          (mode == 'pickupcomplete' || mode == 'delivered')) {
        count++;
      }
    }
    return count;
  }

  /// 3. Best Selling Product (Updated Logic)
  Future<Map<String, dynamic>?> getBestSellingProduct() async {
    final snap = await FirebaseFirestore.instance
        .collection("shops")
        .doc(shopid)
        .collection("sales")
        .get();

    if (snap.docs.isEmpty) return null;

    Map<String, int> productCounts = {};
    Map<String, dynamic> productDataMap = {};

    for (var doc in snap.docs) {
      final data = doc.data();
      String status = data['status'] ?? '';
      String mode = data['deliveryMode'] ?? '';

      // ⭐ LOGIC: Only count if Paid AND (Delivered OR PickupComplete)
      if (status == 'paid' &&
          (mode == 'pickupcomplete' || mode == 'delivered')) {
        String productName = data['productName'] ?? 'Unknown';
        int qty = int.tryParse(data['quantity'].toString()) ?? 0;

        if (productCounts.containsKey(productName)) {
          productCounts[productName] = productCounts[productName]! + qty;
        } else {
          productCounts[productName] = qty;
          productDataMap[productName] =
              data; // Keep ref to data for displaying later
        }
      }
    }

    if (productCounts.isEmpty) return null;

    // Find the key with the highest value
    var bestProductEntry =
        productCounts.entries.reduce((a, b) => a.value > b.value ? a : b);

    // Return the original data for that product
    return productDataMap[bestProductEntry.key];
  }

  /// 4. Low Stock Products (<5)
  Future<List<Map<String, dynamic>>> getLowStockProducts() async {
    final snap = await FirebaseFirestore.instance
        .collection("shops")
        .doc(shopid)
        .collection("products")
        .where("quantity", isLessThan: 5)
        .get();

    return snap.docs.map((d) => d.data()).toList();
  }

  /// 6. Weekly revenue chart (Current Week Only)
  /// Logic: Only shows data for the current week (starting Monday)
  /// filtered by Status='paid' AND (PickupComplete OR Delivered)
  Future<List<double>> getWeeklyRevenue() async {
    // 0 = Monday, 1 = Tuesday ... 6 = Sunday
    List<double> revenue = List.filled(7, 0);

    DateTime now = DateTime.now();
    // Calculate the start of the current week (Monday)
    // If today is Monday(1), subtract 0 days. If Tuesday(2), subtract 1 day.
    DateTime startOfWeek =
        DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));

    final snap = await FirebaseFirestore.instance
        .collection("shops")
        .doc(shopid)
        .collection("sales")
        .where("timestamp", isGreaterThanOrEqualTo: startOfWeek)
        .get();

    for (var doc in snap.docs) {
      final data = doc.data();
      String status = data['status'] ?? '';
      String mode = data['deliveryMode'] ?? '';

      // ⭐ STRICT FILTER LOGIC
      if (status == 'paid' &&
          (mode == 'pickupcomplete' || mode == 'delivered')) {
        DateTime t = (doc["timestamp"] as Timestamp).toDate();
        
        // Calculate weekday index (Monday = 1 in Dart, so we subtract 1 for 0-based index)
        int weekdayIndex = t.weekday - 1; 

        if (weekdayIndex >= 0 && weekdayIndex < 7) {
          revenue[weekdayIndex] += (doc["totalPrice"] as num).toDouble();
        }
      }
    }

    return revenue;
  }

  /// Recent orders stream
  /// Fetches recent 30, but logic inside UI will filter and show valid ones
  Stream<QuerySnapshot> recentOrders() {
    return FirebaseFirestore.instance
        .collection("shops")
        .doc(shopid)
        .collection("sales")
        .orderBy("timestamp", descending: true)
        .limit(30) // Fetch enough to filter down
        .snapshots();
  }

  @override
  void initState() {
    super.initState();
    fetchProducts();
    fetchShopName();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    return Scaffold(
        backgroundColor: const Color.fromARGB(255, 248, 248, 252),
        // -------------------- DRAWER UI --------------------
        drawer: Drawer(
          backgroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                  topRight: Radius.circular(32),
                  bottomRight: Radius.circular(32))),
          child: Stack(
            children: [
              Container(
                height: height,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: [
                        const Color.fromARGB(255, 144, 117, 192),
                        const Color.fromARGB(255, 119, 80, 188),
                        Colors.white,
                        Colors.white
                      ],
                      stops: [0.0, 0.35, 0.35, 1.0],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter),
                ),
                child: Stack(children: [
                  Padding(
                    padding: EdgeInsets.only(
                        top: height * 0.08,
                        left: width * .19,
                        right: width * 0.1,
                        bottom: height * 0.76),
                    child: Container(
                      height: height * 0.3,
                      width: width * 0.4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 30,
                              offset: const Offset(0, 10))
                        ],
                      ),
                      child: Center(
                        child: Container(
                          child: Center(
                              child: Icon(Icons.store,
                                  color: Colors.white.withOpacity(0.9),
                                  size: 32)),
                          height: height * 0.137,
                          width: width * 0.31,
                          decoration: BoxDecoration(
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 2),
                              boxShadow: [
                                BoxShadow(
                                    spreadRadius: 2,
                                    blurRadius: 15,
                                    color: Colors.blue.withOpacity(0.6))
                              ],
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(height * 1)),
                        ),
                      ),
                    ),
                  ),
                  
                  // ⭐ UPDATED: Shop Name (Scrollable)
                  Padding(
                      padding: EdgeInsets.only(
                          top: height * 0.24,
                          left: width * .02,
                          right: width * 0.02,
                          bottom: height * 0.67),
                      child: Container(
                        child: Center(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Text(
                                shopName ?? "Shop App",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 24,
                                  letterSpacing: 0.5,
                                  shadows: [
                                    Shadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4))
                                  ]),
                                                      ),
                            )),
                        decoration:
                            const BoxDecoration(color: Colors.transparent),
                      )),
                ]),
              ),
              Padding(
                padding: EdgeInsets.only(top: height * 0.36),
                child: Material(
                  color: Colors.transparent,
                  child: listtilefn("Home", const Icon(Icons.home), 0),
                ),
              ),
              /*Padding(
                padding: EdgeInsets.only(top: height * 0.44),
                child: Material(
                  color: Colors.transparent,
                  child:
                      listtilefn("Dashboard", const Icon(Icons.dashboard), 1),
                ),
              ),*/
              Padding(
                padding: EdgeInsets.only(top: height * 0.44),
                child: Material(
                  color: Colors.transparent,
                  child:
                      listtilefn("Add Product", const Icon(Icons.add_box), 2),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: height * 0.52),
                child: Material(
                  color: Colors.transparent,
                  child:
                      listtilefn("Inventory", const Icon(Icons.inventory_2), 3),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: height * 0.60),
                child: Material(
                  color: Colors.transparent,
                  child: listtilefn("Pending", const Icon(Icons.schedule), 4),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: height * 0.68),
                child: Material(
                  color: Colors.transparent,
                  child:
                      listtilefn("Profile", const Icon(Icons.account_circle), 5),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: height * 0.76),
                child: Material(
                  color: Colors.transparent,
                  child:
                      listtilefn("Delivery", const Icon(Icons.local_shipping), 6),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                    top: height * 0.91,
                    bottom: height * 0.02,
                    left: width * 0.12,
                    right: width * 0.12),
                child: Container(
                  height: height * 0.06,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    color: Colors.blue[200],
                    boxShadow: [
                      BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 5))
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(26),
                      onTap: () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (context) {
                          return prelogReg();
                        }));
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(right: 12),
                            child:
                                const Icon(Icons.logout, color: Colors.white),
                          ),
                          const Text("Logout",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold))
                        ],
                      ),
                    ),
                  ),
                ),
              )
            ],
          ),
        ),

        //----Body----
        body: Stack(children: [
          bodyselector(height, width),
          if (isUploading) // 👉 overlay only when uploading
            Container(
              color: Colors.black.withOpacity(0.5), // dim background
              child: const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 5,
                ),
              ),
            ),
        ]));
  }

  //---Drawer Listtile---
  Widget listtilefn(String name, Icon icon, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(
          icon.icon,
          color: selecteindex == index ? Colors.blue : Colors.grey.shade600,
        ),
        title: Text(
          name,
          style: TextStyle(
            color: selecteindex == index ? Colors.blue : Colors.grey.shade700,
            fontWeight:
                selecteindex == index ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        selected: selecteindex == index,
        selectedTileColor: Colors.blue.withOpacity(0.1),
        onTap: () {
          Navigator.pop(context);
          setState(() {
            selecteindex = index;
          });
        },
      ),
    );
  }

//---Body selector---
  Widget bodyselector(double height, double width) {
    switch (selecteindex) {
      case 0:
        return buildhomepage(height, width);
      case 1:
        return dashbordpage(height, width);
      case 2:
        return addproduct(
            height,
            width,
            formkey,
            namecontroller,
            product_price,
            category,
            description,
            pickedimage,
            haveimage,
            uploadPreset,
            cloudName,
            pickimage,
            Imageurl,
            shopid,
            isUploading,
            (bool value) => setState(() => isUploading = value),
            pickedimagenuller,
            quantity);
      case 3:
        return inventorypage(
            height,
            width,
            inventorysearch,
            filteredProducts,
            searchInventoryfn,
            shopid,
            formkey,
            namecontroller,
            product_price,
            category,
            description,
            pickedimage,
            haveimage,
            uploadPreset,
            cloudName,
            pickimage,
            Imageurl,
            isUploading,
            (bool value) => setState(() => isUploading = value),
            pickedimagenuller,
            editingOldImageUrl,
            fetchProducts,
            quantity);
      case 4:
        return PickupOrdersPage(
          onBackPress: () {
            setState(() {
              selecteindex = 0; // Go back to Home
            });
          },
          shopId: shopid,
        );
      case 5:
        return profilepage(height, width, storename, location, preciseLocation,
            ownername, gmail, password, shopid);

      case 6:
        return ShopDeliveryConfigPage(
          onBackPress: () {
            setState(() {
              selecteindex = 0; // Go back to Home
            });
          },
          shopId: shopid,
        );
      default:
        return Center(child: Text("Page not found"));
    }
  }

//homepage
  Widget buildhomepage(double height, double width) {
    return CustomScrollView(
      slivers: [
        // ---------------------- APP BAR -------------------------
        SliverAppBar(
          backgroundColor: const Color.fromARGB(255, 149, 114, 209),
          pinned: true,
          expandedHeight: height * 0.07,
          flexibleSpace: const FlexibleSpaceBar(
            title: Text("Home Page"),
          ),
          actions: [
            FutureBuilder(
              future: getLowStockProducts(),
              builder: (context, snap) {
                int count = snap.hasData ? snap.data!.length : 0;

                return Stack(
                  children: [
                    IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.notifications_none,
                            size: 28, color: Colors.white)),
                    if (count > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: CircleAvatar(
                          radius: 10,
                          backgroundColor: Colors.red,
                          child: Text(
                            "$count",
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          ),
                        ),
                      )
                  ],
                );
              },
            )
          ],
        ),

        // ---------------------- WELCOME TEXT -------------------
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            alignment: Alignment.center,
            child: Text(
              "👋 Welcome Back, ${shopName ?? 'Shop Owner'}",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              maxLines: 1, // ⭐ Added: Forces single line
              overflow: TextOverflow.ellipsis, // ⭐ Added: Truncates with "..." if too long
            ),
          ),
        ),

        // ---------------------- SUMMARY CARDS -------------------
        SliverToBoxAdapter(
          child: SizedBox(
            height: height * 0.2,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                SizedBox(width: width * 0.03),

                // Revenue Today
                summaryCard(
                  height,
                  width,
                  title: "Revenue Today",
                  emoji: "💰",
                  future: getTotalRevenueToday(),
                  formatter: (v) => "₹$v",
                  color: Colors.amber[200]!,
                  isScrollable: true,
                ),

                SizedBox(width: width * 0.03),

                // Orders Today
                summaryCard(
                  height,
                  width,
                  title: "Orders Today",
                  emoji: "🛒",
                  future: getTotalOrdersToday(),
                  formatter: (v) => "$v",
                  color: Colors.green[200]!,
                ),

                SizedBox(width: width * 0.03),

                // Best Selling Product
                FutureBuilder(
                  future: getBestSellingProduct(),
                  builder: (context, snap) {
                    String text = "No sales";
                    if (snap.hasData) {
                      text = snap.data!["productName"];
                    }

                    return infoCard(
                      height,
                      width,
                      title: "Best Product",
                      mainText: "🌟 $text",
                      color: Colors.cyan[200]!,
                    );
                  },
                ),

                SizedBox(width: width * 0.03),
              ],
            ),
          ),
        ),

        // ---------------------- LOW STOCK ----------------------
        SliverToBoxAdapter(
          child: FutureBuilder(
            future: getLowStockProducts(),
            builder: (context, snap) {
              if (!snap.hasData || snap.data!.isEmpty) return SizedBox();

              return Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("⚠ Low Stock Products",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Column(
                      children: snap.data!.map<Widget>((p) {
                        return ListTile(
                          leading: CircleAvatar(
                              backgroundImage: NetworkImage(p["imageUrl"])),
                          title: Text(p["name"]),
                          subtitle: Text("Qty: ${p["quantity"]}"),
                        );
                      }).toList(),
                    )
                  ],
                ),
              );
            },
          ),
        ),

        // ---------------------- WEEKLY CHART ---------------------
        SliverToBoxAdapter(
          child: FutureBuilder(
            future: getWeeklyRevenue(),
            builder: (context, snap) {
              if (!snap.hasData) return const SizedBox();

              // Calculate chart limits
              double maxValue = snap.data!.reduce((a, b) => a > b ? a : b);

              // Round up dynamically
              double chartMax = maxValue == 0
                  ? 100
                  : ((maxValue * 1.3) / 1000).ceil() * 1000;

              final screenSize = MediaQuery.of(context).size;
              final chartHeight = screenSize.height * 0.3;
              final chartWidth = screenSize.width * 0.9;

              return Container(
                margin: const EdgeInsets.all(12),
                padding: EdgeInsets.all(chartHeight * 0.04),
                height: chartHeight,
                width: chartWidth,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      blurRadius: 6,
                      color: Colors.black12,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text("Revenue This Week", style: TextStyle(fontWeight: FontWeight.bold),),
                    SizedBox(height: 10),
                    Expanded(
                      child: LineChart(
                        LineChartData(
                          minY: 0,
                          maxY: chartMax,
                          borderData: FlBorderData(
                            show: true,
                            border: Border.all(color: Colors.grey),
                          ),
                          gridData: FlGridData(show: true),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: screenSize.width * 0.12,
                                getTitlesWidget: (value, meta) {
                                  if (value % 1000 == 0 && value <= chartMax) {
                                    return Padding(
                                      padding: EdgeInsets.only(
                                          bottom: screenSize.height * 0.01),
                                      child: Text(
                                        "${(value ~/ 1000)}K",
                                        style: TextStyle(
                                          fontSize: screenSize.width * 0.03,
                                          height: 1.2,
                                        ),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                            rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  // Map 0-6 to M-SU
                                  const days = ["M", "T", "W", "T", "F", "SA", "SU"];
                      
                                  if (value % 1 == 0 &&
                                      value >= 0 &&
                                      value <= 6) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        days[value.toInt()],
                                        style: TextStyle(
                                          fontSize: screenSize.width * 0.03,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                          ),
                          clipData: FlClipData.all(),
                          lineBarsData: [
                            LineChartBarData(
                              isCurved: true,
                              barWidth: screenSize.width * 0.01,
                              color: Colors.deepPurple,
                              dotData: FlDotData(show: true),
                              spots: List.generate(
                                7,
                                (i) => FlSpot(
                                  i.toDouble(),
                                  snap.data![i],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        // ---------------------- RECENT ORDERS -------------------
        SliverToBoxAdapter(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text("Recent Completed Orders",
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              StreamBuilder(
                stream: recentOrders(),
                builder: (context, snap) {
                  if (!snap.hasData) return const Center(child: CircularProgressIndicator());

                  // ⭐ FILTER LOGIC: Apply logic client-side on the streamed documents
                  var filteredDocs = snap.data!.docs.where((d) {
                    var data = d.data() as Map<String, dynamic>;
                    String status = data['status'] ?? '';
                    String mode = data['deliveryMode'] ?? '';
                    return status == 'paid' && 
                           (mode == 'pickupcomplete' || mode == 'delivered');
                  }).toList();

                  if (filteredDocs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text("No recent completed orders."),
                    );
                  }

                  return Column(
                    children: filteredDocs.map<Widget>((d) {
                      var data = d.data() as Map<String, dynamic>;
                      DateTime t = (data["timestamp"] as Timestamp).toDate();
                      DateTime now = DateTime.now();
                      bool isToday = t.year == now.year &&
                          t.month == now.month &&
                          t.day == now.day;

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: NetworkImage(data["productImage"]),
                        ),
                        title: Text(data["productName"]),
                        subtitle: Text(
                            "${data["quantity"]} pcs · ₹${data["totalPrice"]}"),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              isToday
                                  ? TimeOfDay.fromDateTime(t).format(context)
                                  : "${t.day}/${t.month}/${t.year}",
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(data['deliveryMode'] == 'pickupcomplete' ? "Picked Up" : "Delivered", style: const TextStyle(fontSize: 10, color: Colors.green),)
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              )
            ],
          ),
        ),
      ],
    );
  }

  Widget summaryCard(
    double height,
    double width, {
    required String title,
    required String emoji,
    required Future future,
    required String Function(dynamic) formatter,
    required Color color,
    bool isScrollable = false,
  }) {
    return Container(
      height: height * 0.14,
      width: width * 0.34,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: FutureBuilder(
        future: future,
        builder: (context, snap) {
          final content =
              "$emoji ${snap.hasData ? formatter(snap.data) : '...'}";

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              isScrollable
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child:
                          Text(content, style: const TextStyle(fontSize: 22)),
                    )
                  : Text(content, style: const TextStyle(fontSize: 22)),
              Text(
                title,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget infoCard(
    double height,
    double width, {
    required String title,
    required String mainText,
    required Color color,
  }) {
    return Container(
      height: height * 0.14,
      width: width * 0.34,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(mainText, style: const TextStyle(fontSize: 20)),
          Text(title),
        ],
      ),
    );
  }

//homepage ends here

  //---DashbordPage---
  Widget dashbordpage(double height, double width) {
    final pieSections = [
      PieChartSectionData(
        value: 40,
        title: "T-shirt",
        color: Colors.indigo,
        radius: 45,
        titleStyle: const TextStyle(color: Colors.white),
      ),
      PieChartSectionData(
        value: 25,
        title: "Mug",
        color: Colors.orange,
        radius: 45,
        titleStyle: const TextStyle(color: Colors.white),
      ),
      PieChartSectionData(
        value: 20,
        title: "Cap",
        color: Colors.green,
        radius: 45,
        titleStyle: const TextStyle(color: Colors.white),
      ),
      PieChartSectionData(
        value: 15,
        title: "Hoodie",
        color: Colors.pinkAccent,
        radius: 45,
        titleStyle: const TextStyle(color: Colors.white),
      ),
    ];
    return CustomScrollView(
      slivers: [
        silverappbarfn(
          "Dashbord",
          height,
        ),
        SliverToBoxAdapter(
            child: Container(
          child: Center(
              child: Center(
            child: Container(
              height: height * 0.4,
              width: width * 0.8,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    spreadRadius: 2,
                  )
                ],
              ),
              child: PieChart(
                PieChartData(
                  sections: pieSections,
                  centerSpaceRadius: 40,
                  sectionsSpace: 2,
                ),
              ),
            ),
          )),
        ))
      ],
    );
  }

  //----Settings page----
  Widget settingspage(double height, double width) {
    return CustomScrollView(
      slivers: [silverappbarfn("Settings", height)],
    );
  }
}