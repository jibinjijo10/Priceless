import 'dart:async';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:smartpricetracker/User/OrderStatus.dart';
import 'package:smartpricetracker/User/cartpage.dart';

import 'package:smartpricetracker/User/productshowpageforuser.dart';
import 'package:smartpricetracker/flushbar.dart';
import 'package:smartpricetracker/prelogin&Regpage.dart';
import 'package:smartpricetracker/sucess_flushbar.dart';
import 'package:smartpricetracker/textfieldbuilder/textfieldbuilder.dart';
import 'package:smartpricetracker/User/usersliverappbarfnsearch.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class userpage extends StatefulWidget {
  final String userId;
  const userpage({super.key, required this.userId});

  @override
  State<userpage> createState() => _userpageState();
}

class _userpageState extends State<userpage> {
  int activeIndex = 0;
  bool isselected = false;
  int selecteindex = 0;

  List<Map<String, dynamic>> randomProducts = [];
  bool randomLoading = true;

  //Floating button in home
  double? fabLeft; // auto-center on first layout
  double fabBottom = 20; // distance from bottom
  final double fabWidth = 108; // size of floating button
  final double fabHeight = 60;

  //Recent map
  List<Map<String, dynamic>> recentProducts = [];
  bool recentLoading = true;

  // ⭐ USER NAME VARIABLE (Prevents Blinking)
  String drawerUserName = "Priceley App"; 

  //----Controllers------
  CarouselSliderController controller = CarouselSliderController();
  TextEditingController homesearch = TextEditingController();

  // ------------------------ HELPER: CHECK SHOP CONFIG ------------------------
  Future<bool> checkShopDeliverability(String shopId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('delivery')
          .doc('config')
          .get();

      if (!doc.exists) {
        return true; 
      }

      final data = doc.data();
      bool home = data?['isHomeDeliveryEnabled'] ?? false;
      bool store = data?['isStorePickupEnabled'] ?? false;

      return home || store; 
    } catch (e) {
      print("Error checking shop config: $e");
      return false; // Fail safe
    }
  }

  // ------------------------ ADD TO CART ------------------------
  Future<void> addToCart(Map<String, dynamic> product) async {
    try {
      String userId = widget.userId;
      String productId = product["productId"];
      String shopId = product["shopId"];

      // ⭐ SAFETY CHECK: Check deliverability before adding
      bool isDeliverable = await checkShopDeliverability(shopId);
      if (!isDeliverable) {
         showAwesomeFlushbar(
          context,
          "Unavailable",
          "This shop is currently not accepting orders.",
        );
        return;
      }

      final cartRef = FirebaseFirestore.instance
          .collection("users")
          .doc(userId)
          .collection("cart")
          .doc(productId);

      // Check if item already exists in cart
      final existing = await cartRef.get();

      if (existing.exists) {
        showAwesomeFlushbar(
          context,
          "Already in Cart",
          "${product['name']} is already added!",
        );
        return;
      }

      // ⭐ FETCH SHOP NAME FROM FIRESTORE
      final shopSnapshot = await FirebaseFirestore.instance
          .collection("shops")
          .doc(shopId)
          .get();

      String shopName = shopSnapshot.data()?["storeName"] ??
          shopSnapshot.data()?["shopName"] ??
          "Unknown Shop";

      // ⭐ ADD PRODUCT TO CART WITH SHOP DETAILS
      await cartRef.set({
        "productId": productId,
        "name": product["name"],
        "price": product["price"],
        "imageUrl": product["imageUrl"],
        "quantity": 1,
        "timestamp": Timestamp.now(),

        // ⭐ ADDED FIELDS
        "shopId": shopId,
        "shopName": shopName,
      });

      // Success Message
      showAwesomeFlushbarsucess(
        context,
        "Added to Cart",
        "${product['name']} added from $shopName!",
      );
    } catch (e) {
      print("🔥 Add to Cart Error: $e");
    }
  }

  //Data to get All Documents for carosil---
  Future<void> fetchRandomProducts() async {
    try {
      setState(() {
        randomLoading = true;
      });

      final query =
          await FirebaseFirestore.instance.collectionGroup("products").get();

      List<Map<String, dynamic>> allProducts = query.docs.map((e) {
        return e.data() as Map<String, dynamic>;
      }).where((product) {
        // ⭐ FILTER: Remove items with quantity <= 0
        int qty = int.tryParse(product["quantity"].toString()) ?? 0;
        return qty > 0;
      }).toList();

      allProducts.shuffle(); // RANDOMIZE LIST

      randomProducts = allProducts.take(10).toList(); // PICK 10

      setState(() {
        randomLoading = false;
      });
    } catch (e) {
      print("🔥 ERROR fetching random products: $e");
      setState(() {
        randomLoading = false;
      });
    }
  }

  //fetch data for recent
  Future<void> fetchRecentProducts() async {
    try {
      setState(() {
        recentLoading = true;
      });

      final firestore = FirebaseFirestore.instance;

      // 5 months back
      DateTime fiveMonthsAgo = DateTime.now().subtract(Duration(days: 150));

      final query = await firestore
          .collection("users")
          .doc(widget.userId)
          .collection("recent")
          .where("timestamp", isGreaterThan: Timestamp.fromDate(fiveMonthsAgo))
          .get();

      List<Map<String, dynamic>> allRecents =
          query.docs.map((e) => e.data() as Map<String, dynamic>).toList();

      allRecents.shuffle(); // RANDOMIZE LIST

      recentProducts = allRecents.take(5).toList(); // TAKE ONLY 5

      setState(() {
        recentLoading = false;
      });
    } catch (e) {
      print("🔥 ERROR fetching recent products: $e");
      setState(() {
        recentLoading = false;
      });
    }
  }

  //---FetchproductusindId
  Future<Map<String, dynamic>?> fetchProductById(String productId) async {
    try {
      final query = await FirebaseFirestore.instance
          .collectionGroup("products")
          .where("productId", isEqualTo: productId)
          .get();

      if (query.docs.isNotEmpty) {
        return query.docs.first.data();
      }
    } catch (e) {
      print("🔥 Error fetching product: $e");
    }
    return null;
  }

  //---Add Function to Fetch 20 Random Products---
  List<Map<String, dynamic>> random20 = [];
  bool random20Loading = true;

  Future<void> fetchRandom20Products() async {
    try {
      setState(() => random20Loading = true);

      final snapshot =
          await FirebaseFirestore.instance.collectionGroup("products").get();

      List<Map<String, dynamic>> all = snapshot.docs.map((e) {
        return e.data() as Map<String, dynamic>;
      }).where((product) {
        // ⭐ FILTER: Remove items with quantity <= 0
        int qty = int.tryParse(product["quantity"].toString()) ?? 0;
        return qty > 0;
      }).toList();

      all.shuffle(); // randomize

      List<Map<String, dynamic>> selected = all.take(20).toList();

      // ⭐ PRE-FETCH DELIVERY STATUS FOR THESE 20 ITEMS
      await Future.wait(selected.map((product) async {
        String sId = product["shopId"];
        bool isDeliverable = await checkShopDeliverability(sId);
        product["isDeliverable"] = isDeliverable;
      }));

      random20 = selected;

      setState(() => random20Loading = false);
    } catch (e) {
      print("🔥 Random 20 Fetch Error: $e");
      setState(() => random20Loading = false);
    }
  }

  // ⭐ NEW FUNCTION: Fetch User Name Once
  Future<void> _fetchUserName() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();
      
      if (doc.exists && mounted) {
        setState(() {
          drawerUserName = doc['name'] ?? "Priceley App";
        });
      }
    } catch (e) {
      print("Error fetching username: $e");
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchUserName(); // ⭐ Fetch Name on Init
    fetchRandomProducts();
    fetchRecentProducts();
    fetchRandom20Products();

    Timer.periodic(Duration(minutes: 15), (timer) {
      fetchRandomProducts();
    });

    Timer.periodic(Duration(minutes: 30), (timer) {
      fetchRecentProducts();
    });

    homesearch.addListener(() {
      setState(() {
      });
    });
  }

  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 248, 248, 252),
      // -------------------- NEW DRAWER UI --------------------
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
                      const Color.fromARGB(255, 97, 95, 212),
                      const Color.fromARGB(255, 70, 68, 211),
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
                            child: Icon(Icons.person_outline_rounded,
                                color: Colors.white.withOpacity(0.9),
                                size: 28)),
                        height: height * 0.137,
                        width: width * 0.31,
                        decoration: BoxDecoration(
                            border: Border.all(
                                color: Colors.white.withOpacity(0.3), width: 2),
                            boxShadow: [
                              BoxShadow(
                                  spreadRadius: 2,
                                  blurRadius: 15,
                                  color: const Color.fromARGB(255, 22, 120, 177)
                                      .withOpacity(0.6))
                            ],
                            color: const Color.fromARGB(255, 62, 149, 199),
                            borderRadius: BorderRadius.circular(height * 1)),
                      ),
                    ),
                  ),
                ),
                Padding(
                    padding: EdgeInsets.only(
                        top: height * 0.24,
                        left: width * .02,
                        right: width * 0.02,
                        bottom: height * 0.67),
                    child: Container(
                      child: Center(
                          // ⭐ UPDATED: Uses state variable instead of FutureBuilder
                          child: Text(
                        drawerUserName,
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
                      )),
                      decoration:
                          const BoxDecoration(color: Colors.transparent),
                    )),
              ]),
            ),
            Padding(
              padding: EdgeInsets.only(top: height * 0.36),
              child: Material(
                color: Colors.transparent, // keep background clear
                child: listtilefn("Home", const Icon(Icons.home_rounded), 0),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: height * 0.44),
              child: Material(
                color: Colors.transparent, // keep background clear
                child: listtilefn(
                    "My Orders", const Icon(Icons.receipt_long), 1),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                  top: height * 0.87,
                  bottom: height * 0.07,
                  left: width * 0.12,
                  right: width * 0.12),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    color: const Color.fromARGB(255, 62, 149, 199),
                    boxShadow: [
                      BoxShadow(
                          color: const Color.fromARGB(255, 62, 149, 199)
                              .withOpacity(0.4),
                          blurRadius: 15,
                          offset: const Offset(0, 8))
                    ]),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(26),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) {
                          return prelogReg();
                        }),
                      );
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.logout_rounded,
                            color: Colors.white, size: 20),
                        SizedBox(width: 12),
                        Text("Logout",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 16))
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
      body: bodyselector(height, width),
    );
  }

  //---Listtlefn---
  Widget listtilefn(String name, Icon icon, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(
          icon.icon,
          size: 24,
          color: selecteindex == index
              ? const Color.fromARGB(255, 62, 149, 199)
              : Colors.grey.shade500,
        ),
        title: Text(
          name,
          style: TextStyle(
            color: selecteindex == index
                ? const Color.fromARGB(255, 62, 149, 199)
                : Colors.grey.shade700,
            fontWeight:
                selecteindex == index ? FontWeight.w700 : FontWeight.w500,
            fontSize: 15,
          ),
        ),
        selected: selecteindex == index,
        selectedTileColor:
            const Color.fromARGB(255, 62, 149, 199).withOpacity(0.08),
        onTap: () {
          Navigator.pop(context);
          setState(() {
            selecteindex = index;
          });
        },
      ),
    );
  }

  //---bodyselector---

  Widget bodyselector(double height, double width) {
    switch (selecteindex) {
      case 0:
        return homePage(
          height,
          width,
        );
        case 1:
        return OrderStatusPage(
          onBackPress: () {
            setState(() {
              selecteindex = 0; // Go back to Home
            });
          },
          userId: widget.userId,
        );

      default:
        return Center(child: Text("Page not found"));
    }
  }

  //------HomePage-------
  Widget homePage(double height, double width) {
    // Set initial center position for the floating button
    fabLeft ??= (width - fabWidth) / 2;

    // ⭐ LIVE SEARCH CHECK ⭐
    // If the user has typed something, we show search results instead of the dashboard.
    bool isSearching = homesearch.text.trim().isNotEmpty;
    String searchQuery = homesearch.text.trim().toLowerCase();

    return Stack(
      children: [
        // -------------------- MAIN CONTENT (SCROLL VIEW) --------------------
        CustomScrollView(
          slivers: [
            silverappbarfnsearch(
              "Priceley",
              height,
              width,
              homesearch,
              context,
              widget.userId,
            ),

            if (!isSearching) ...[
              // ===============================================
              // 🔽 NORMAL HOME VIEW (When NOT searching) 🔽
              // ===============================================

              // ---------------- CAROUSEL ----------------
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    SizedBox(height: height * 0.01),
                    _carouselSliderfn(height, width),
                  ],
                ),
              ),

              // ---------------- RECENT TITLE ----------------
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    "Recent",
                    style: TextStyle(fontSize: height * 0.02),
                  ),
                ),
              ),

              // ---------------- RECENT PRODUCTS ----------------
              SliverToBoxAdapter(
                child: Container(
                  height: height * 0.32,
                  child: recentLoading
                      ? Center(child: CircularProgressIndicator())
                      : recentProducts.isEmpty
                          ? Center(child: Text("No recent viewed products"))
                          : ListView.separated(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 16.0, vertical: height * 0.01),
                              scrollDirection: Axis.horizontal,
                              itemCount: recentProducts.length,
                              separatorBuilder: (_, __) => SizedBox(width: 15),
                              itemBuilder: (context, index) {
                                final data = recentProducts[index];

                                return Container(
                                  width: width * 0.45,
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(height * 0.02),
                                    color: Colors.white,
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color.fromARGB(
                                                255, 97, 95, 212)
                                            .withOpacity(0.25),
                                        blurRadius: 15,
                                        spreadRadius: 1,
                                        offset: const Offset(0, 4),
                                      )
                                    ],
                                  ),
                                  child: Stack(
                                    children: [
                                      Padding(
                                        padding: EdgeInsets.only(
                                            top: height * 0.01,
                                            left: width * 0.02,
                                            right: width * 0.02),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                              height * 0.02),
                                          child: GestureDetector(
                                            onTap: () async {
                                              final id = data["productId"];
                                              final prod =
                                                  await fetchProductById(id);
                                              if (prod != null) {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        productshowpage(
                                                      image: prod["imageUrl"],
                                                      name: prod["name"],
                                                      description:
                                                          prod["description"],
                                                      userId: widget.userId,
                                                      shopId: prod["shopId"],
                                                      productId: id,
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                            child: Image.network(
                                              data["imageUrl"],
                                              height: height * 0.17,
                                              width: width * 0.45,
                                            ),
                                          ),
                                        ),
                                      ),
                                      // ⭐ SCROLLABLE NAME IN RECENT
                                      Positioned(
                                        top: height * 0.18,
                                        left: 10,
                                        right: 10,
                                        child: SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Text(
                                            data["name"],
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: height * 0.22,
                                        left: 10,
                                        right: 10,
                                        child: Text(
                                          "₹ ${data["price"]}",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 10,
                                        left: 10,
                                        right: 10,
                                        child: GestureDetector(
                                          onTap: () async {
                                            final prod = await fetchProductById(
                                                data["productId"]);
                                            if (prod != null) {
                                              await addToCart(prod);
                                            }
                                          },
                                          child: Container(
                                            height: height * 0.04,
                                            decoration: BoxDecoration(
                                              color: Colors.blue,
                                              borderRadius: BorderRadius.circular(
                                                  height * 0.02),
                                            ),
                                            child: Center(
                                              child: Text(
                                                "Add to Cart",
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),
              ),

              // ---------------- RECOMMENDED TITLE ----------------
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.only(left: 16.0, right: 16.0, top: 10),
                  child: Text(
                    "Recommended for You",
                    style: TextStyle(
                        fontSize: height * 0.02, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              // ---------------- RECOMMENDED GRID ----------------
              SliverToBoxAdapter(
                child: random20Loading
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    : GridView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 10),
                        itemCount: random20.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: height * 0.30,
                        ),
                        itemBuilder: (context, index) {
                          final product = random20[index];
                          // ⭐ CHECK IF DELIVERABLE (Fetched in fetchRandom20Products)
                          bool isDeliverable = product["isDeliverable"] ?? true;

                          return GestureDetector(
                            onTap: () async {
                              final prod =
                                  await fetchProductById(product["productId"]);
                              if (prod != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => productshowpage(
                                      image: prod["imageUrl"],
                                      name: prod["name"],
                                      description: prod["description"],
                                      userId: widget.userId,
                                      shopId: prod["shopId"],
                                      productId: prod["productId"],
                                    ),
                                  ),
                                );
                              }
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.blue.withOpacity(0.2),
                                    blurRadius: 15,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                              ),
                              child: Column(
                                children: [
                                  SizedBox(height: 10),
                                  Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                          product["imageUrl"],
                                          height: height * 0.14,
                                          width: width * 0.34,
                                        ),
                                      ),
                                      // ⭐ OVERLAY IF NOT DELIVERABLE
                                      if (!isDeliverable)
                                        Container(
                                          height: height * 0.14,
                                          width: width * 0.34,
                                          decoration: BoxDecoration(
                                            color: Colors.black.withOpacity(0.6),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Center(
                                            child: Text(
                                              "Not Deliverable",
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  SizedBox(height: 6),
                                  // ⭐ SCROLLABLE NAME IN RECOMMENDED
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0),
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Text(
                                        product["name"],
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    "₹ ${product["price"]}",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.green,
                                    ),
                                  ),
                                  Spacer(),
                                  Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 8),
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: isDeliverable
                                            ? Colors.blue
                                            : Colors.grey, // ⭐ Grey if disabled
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                              height * 0.02),
                                        ),
                                        minimumSize: Size(
                                            double.infinity, height * 0.04),
                                      ),
                                      onPressed: isDeliverable
                                          ? () => addToCart(product)
                                          : null, // ⭐ Disable button
                                      child: Text(
                                          isDeliverable
                                              ? "Add to Cart"
                                              : "Unavailable",
                                          style:
                                              TextStyle(color: Colors.white)),
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ] else ...[
              // ==================================================
              // 🔍 LIVE SEARCH RESULTS VIEW (When Searching) 🔍
              // ==================================================
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    "Search Results for '$searchQuery'",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800]),
                  ),
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collectionGroup("products")
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return SliverToBoxAdapter(
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Center(
                          child: Text("No products available to search")),
                    );
                  }

                  // ⭐ FILTER RESULTS LIVE HERE ⭐
                  var filteredDocs = snapshot.data!.docs.where((doc) {
                    var data = doc.data() as Map<String, dynamic>;
                    String name = data["name"].toString().toLowerCase();

                    // ⭐ QUANTITY CHECK
                    int qty = int.tryParse(data["quantity"].toString()) ?? 0;

                    return name.contains(searchQuery) && qty > 0;
                  }).toList();

                  if (filteredDocs.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Center(
                          child: Padding(
                        padding: const EdgeInsets.only(top: 50.0),
                        child: Text("No items found matching '$searchQuery'"),
                      )),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          var data = filteredDocs[index].data()
                              as Map<String, dynamic>;

                          // ⭐ USE FUTURE BUILDER FOR SEARCH ITEMS TO CHECK SHOP STATUS
                          return FutureBuilder<bool>(
                            future: checkShopDeliverability(data["shopId"]),
                            builder: (context, deliverableSnapshot) {
                              bool isDeliverable =
                                  deliverableSnapshot.data ?? true;
                              if (deliverableSnapshot.connectionState ==
                                  ConnectionState.waiting) {
                                // While loading status, assume deliverable or show small loader
                                // We keep it simple to avoid UI jumping
                              }

                              return GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => productshowpage(
                                        image: data["imageUrl"],
                                        name: data["name"],
                                        description: data["description"],
                                        userId: widget.userId,
                                        shopId: data["shopId"],
                                        productId: data["productId"],
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    color: Colors.white,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.purple.withOpacity(0.1),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                        offset: const Offset(0, 4),
                                      )
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      SizedBox(height: 10),
                                      Stack(
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: Image.network(
                                              data["imageUrl"],
                                              height: height * 0.14,
                                              width: width * 0.34,
                                            ),
                                          ),
                                          // ⭐ OVERLAY IF NOT DELIVERABLE
                                          if (!isDeliverable)
                                            Container(
                                              height: height * 0.14,
                                              width: width * 0.34,
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withOpacity(0.6),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  "Not Deliverable",
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      SizedBox(height: 6),
                                      // ⭐ SCROLLABLE NAME IN SEARCH RESULTS
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8.0),
                                        child: SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Text(
                                            data["name"],
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        "₹ ${data["price"]}",
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.green,
                                        ),
                                      ),
                                      Spacer(),
                                      Padding(
                                        padding:
                                            EdgeInsets.symmetric(horizontal: 8),
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: isDeliverable
                                                ? Colors.blue
                                                : Colors.grey, // ⭐ Grey
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      height * 0.02),
                                            ),
                                            minimumSize: Size(
                                                double.infinity, height * 0.04),
                                          ),
                                          onPressed: isDeliverable
                                              ? () => addToCart(data)
                                              : null, // ⭐ Disable
                                          child: Text(
                                              isDeliverable
                                                  ? "Add"
                                                  : "Unavailable",
                                              style: TextStyle(
                                                  color: Colors.white)),
                                        ),
                                      ),
                                      SizedBox(height: 8),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        childCount: filteredDocs.length,
                      ),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: height * 0.30,
                      ),
                    ),
                  );
                },
              ),
            ],

            // padding so last grid item won't hide under button
            SliverToBoxAdapter(
              child: SizedBox(height: fabHeight + 40),
            ),
          ],
        ),

        // -------------------- NEW ANIMATED FLOATING CART BUTTON --------------------
        Positioned(
          left: fabLeft!,
          bottom: fabBottom,
          child: GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                fabLeft =
                    (fabLeft! + details.delta.dx).clamp(0.0, width - fabWidth);
                fabBottom = (fabBottom - details.delta.dy)
                    .clamp(0.0, height - fabHeight);
              });
            },
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => CartPage(userId: widget.userId)),
              );
            },
            child: Container(
              width: fabWidth,
              height: fabHeight,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color.fromARGB(255, 158, 124, 216),
                    const Color.fromARGB(255, 177, 107, 189),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                    color: Colors.white.withOpacity(0.4), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color.fromARGB(255, 158, 124, 216)
                        .withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.shopping_bag_outlined,
                      color: Colors.white, size: 26),
                  SizedBox(width: 8),
                  Text("Cart",
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                ],
              ),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .shimmer(duration: 2000.ms, color: Colors.white24)
                .animate()
                .scale(duration: 200.ms, curve: Curves.easeOutBack),
          ),
        ),
      ],
    );
  }

  //------------Carouselslider for shuffling-------------
  Widget _carouselSliderfn(double height, double width) {
    if (randomLoading) {
      return Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        CarouselSlider(
          carouselController: controller,
          items: randomProducts.map((product) {
            double newPrice =
                double.tryParse(product["price"]?.toString() ?? "0") ?? 0;
            double oldPrice =
                double.tryParse(product["oldPrice"]?.toString() ?? "0") ?? 0;

            bool hasOffer = oldPrice > newPrice;
            double offerPercent =
                hasOffer ? ((oldPrice - newPrice) / oldPrice) * 100 : 0;

            return Container(
              width: width,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height * 0.02),
                color: Color.fromARGB(255, 230, 216, 241),
              ),
              child: Stack(
                children: [
                  // IMAGE
                  Positioned(
                    right: width * 0.02,
                    top: height * 0.015,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(height * 0.015),
                      child: GestureDetector(
                        onTap: () async {
                          final id = product["productId"];

                          final productData = await fetchProductById(id);

                          if (productData != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => productshowpage(
                                  image: productData["imageUrl"],
                                  name: productData["name"],
                                  description: productData["description"],
                                  userId: widget.userId,
                                  shopId: productData["shopId"],
                                  productId: id,
                                ),
                              ),
                            );
                          }
                        },
                        child: Image.network(
                          product["imageUrl"],
                          height: height * 0.12,
                          width: width * 0.40,
                        ),
                      ),
                    ),
                  ),

                  // ⭐ SCROLLABLE NAME IN CAROUSEL
                  Positioned(
                    left: width * 0.02,
                    top: height * 0.02,
                    right: width * 0.44, // Constrain width so it doesn't hit image
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Text(
                        product["name"],
                        style: TextStyle(
                            fontSize: height * 0.02, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                  // OLD PRICE
                  if (hasOffer)
                    Positioned(
                      left: width * 0.02,
                      top: height * 0.065,
                      child: Text(
                        "₹${oldPrice.toStringAsFixed(0)}",
                        style: TextStyle(
                          fontSize: height * 0.02,
                          color: Colors.red,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ),

                  // NEW PRICE
                  Positioned(
                    left: width * 0.02,
                    top: hasOffer ? height * 0.095 : height * 0.065,
                    child: Text(
                      "₹${newPrice.toStringAsFixed(0)}",
                      style: TextStyle(
                        fontSize: height * 0.027,
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // OFFER BADGE
                  if (hasOffer)
                    Positioned(
                      right: width * 0.02,
                      top: height * 0.01,
                      child: Container(
                        padding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(12)),
                        child: Text(
                          "${offerPercent.toStringAsFixed(0)}% OFF",
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
          options: CarouselOptions(
            height: height * 0.16,
            autoPlay: true,
            enlargeCenterPage: true,
            viewportFraction: 0.9,
            onPageChanged: (i, _) => setState(() => activeIndex = i),
          ),
        ),
        AnimatedSmoothIndicator(
          activeIndex: activeIndex,
          count: randomProducts.length,
          effect: JumpingDotEffect(dotHeight: 10, dotWidth: 10, jumpScale: 2),
        )
      ],
    );
  }
}