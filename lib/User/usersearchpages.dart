import 'package:another_flushbar/flushbar_route.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:smartpricetracker/User/productshowpageforuser.dart';
import 'package:smartpricetracker/flushbar.dart';
import 'package:smartpricetracker/sucess_flushbar.dart';
import 'dart:ui';

// ⭐ IMPORTS for Automatic Location
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class userserchpageresultt extends StatefulWidget {
  final String query;
  final String userId;

  userserchpageresultt({super.key, required this.query, required this.userId});

  @override
  State<userserchpageresultt> createState() => _userserchpageresulttState();
}

class _userserchpageresulttState extends State<userserchpageresultt> {
  TextEditingController searchdata = TextEditingController();

  // Variables for Location Filtering
  String? selectedLocation;
  List<String> allowedShopIds = [];
  bool isLocationFilterActive = false;
  bool isGettingLocation = false; // To show loading spinner

  // ⭐ Variables for Distance Logic
  Position? _currentUserPosition; // Stores user GPS if Locator is used
  // Stores shop coordinates: Key = shopId, Value = {lat, long}
  final Map<String, Map<String, double>> _shopCoordinatesCache = {};

  @override
  void initState() {
    super.initState();
    searchdata.text = widget.query;
    searchdata.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    searchdata.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // ⭐ NEW HELPER: CHECK DELIVERABILITY
  // ---------------------------------------------------------------------------
  Future<bool> checkShopDeliverability(String shopId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .collection('delivery')
          .doc('config')
          .get();

      if (!doc.exists) {
        // If config doesn't exist, assume deliverable (or change to false if you prefer strictness)
        return true;
      }

      final data = doc.data();
      bool home = data?['isHomeDeliveryEnabled'] ?? false;
      bool store = data?['isStorePickupEnabled'] ?? false;

      // Returns TRUE if at least one option is enabled
      // Returns FALSE if BOTH are disabled
      return home || store;
    } catch (e) {
      print("Error checking shop config: $e");
      return false; // Fail safe
    }
  }

  // ---------------------------------------------------------------------------
  // ⭐ COMPLEX FILTER LOGIC: Parent Field OR Subcollection Field
  // ---------------------------------------------------------------------------
  Future<void> filterByLocation(String locationQuery,
      {Position? userGps}) async {
    if (locationQuery.isEmpty) {
      setState(() {
        isLocationFilterActive = false;
        allowedShopIds = [];
        selectedLocation = null;
        _currentUserPosition = null; // Reset GPS if cleared
      });
      return;
    }

    setState(() {
      // If userGps is passed, we save it to show distance.
      // If null (manual search), distance won't show.
      _currentUserPosition = userGps;
      isLocationFilterActive = true;
      selectedLocation = locationQuery;
      allowedShopIds = []; // Clear previous
      _shopCoordinatesCache.clear(); // Clear cache
    });

    try {
      String searchLower = locationQuery.toLowerCase();
      List<String> tempIds = [];

      // 1. Get ALL shops first
      QuerySnapshot shopsSnapshot =
          await FirebaseFirestore.instance.collection('shops').get();

      // 2. Iterate and check Subcollections
      for (var doc in shopsSnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        Map<String, dynamic> shopInfo = data['shopInfo'] ?? {};

        // Check 1: Basic Location (Parent Doc)
        String basicLoc = (shopInfo['location'] ?? "").toString().toLowerCase();
        bool matchFound = basicLoc.contains(searchLower);

        double? shopLat;
        double? shopLong;

        // Check 2: Precise Location (Subcollection)
        try {
          DocumentSnapshot subDoc = await doc.reference
              .collection('locationdetails')
              .doc('current')
              .get();

          if (subDoc.exists) {
            Map<String, dynamic> subData =
                subDoc.data() as Map<String, dynamic>;
            String preciseLoc =
                (subData['preciseLocation'] ?? "").toString().toLowerCase();

            // If match not found in parent, check here
            if (!matchFound && preciseLoc.contains(searchLower)) {
              matchFound = true;
            }

            // Capture coordinates for distance calculation
            if (subData.containsKey('latitude') &&
                subData.containsKey('longitude')) {
              shopLat = (subData['latitude'] as num).toDouble();
              shopLong = (subData['longitude'] as num).toDouble();
            }
          }
        } catch (e) {
          print("Error reading subcollection for ${doc.id}: $e");
        }

        // 3. If Match Found, Add to list
        if (matchFound) {
          tempIds.add(doc.id);
          // Cache coordinates if available
          if (shopLat != null && shopLong != null) {
            _shopCoordinatesCache[doc.id] = {'lat': shopLat, 'long': shopLong};
          }
        }
      }

      if (mounted) {
        setState(() {
          allowedShopIds = tempIds;
        });
      }

      print("✅ Found ${tempIds.length} shops matching '$locationQuery'");
    } catch (e) {
      print("🔥 Error filtering location: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // ⭐ DISTANCE CALCULATION & FORMATTING
  // ---------------------------------------------------------------------------
  String _calculateDistance(String shopId) {
    // If no user GPS (manual search), return empty string
    if (_currentUserPosition == null) return "";

    // If shop coords not found, return empty
    if (!_shopCoordinatesCache.containsKey(shopId)) return "";

    double shopLat = _shopCoordinatesCache[shopId]!['lat']!;
    double shopLong = _shopCoordinatesCache[shopId]!['long']!;

    // Calc distance in meters
    double distanceInMeters = Geolocator.distanceBetween(
      _currentUserPosition!.latitude,
      _currentUserPosition!.longitude,
      shopLat,
      shopLong,
    );

    // Format: "If only in meter only meter, if only km km, if combined show in km and meter"
    if (distanceInMeters < 1000) {
      return "${distanceInMeters.toStringAsFixed(0)} m";
    } else {
      int km = (distanceInMeters / 1000).floor();
      int remainingMeters = (distanceInMeters % 1000).round();

      if (remainingMeters == 0) {
        return "$km km";
      } else {
        return "$km km $remainingMeters m";
      }
    }
  }

  //---Add to Cart---
  Future<void> addToCart(Map<String, dynamic> product) async {
    try {
      String userId = widget.userId;
      String productId = product["productId"];
      String shopId = product["shopId"] ?? "";

      final cartRef = FirebaseFirestore.instance
          .collection("users")
          .doc(userId)
          .collection("cart")
          .doc(productId);

      final existing = await cartRef.get();

      if (existing.exists) {
        showAwesomeFlushbar(
          context,
          "Already in Cart",
          "${product['name']} is already added!",
        );
        return;
      }

      String shopName = "Unknown Shop";
      if (shopId.isNotEmpty) {
        final shopSnap = await FirebaseFirestore.instance
            .collection("shops")
            .doc(shopId)
            .get();
        if (shopSnap.exists) {
          shopName = shopSnap.data()?["storeName"] ??
              shopSnap.data()?["shopInfo"]?["name"] ??
              "Unknown Shop";
        }
      }

      await cartRef.set({
        "productId": productId,
        "name": product["name"],
        "price": product["price"],
        "imageUrl": product["imageUrl"],
        "quantity": 1,
        "timestamp": Timestamp.now(),
        "shopId": shopId,
        "shopName": shopName,
      });

      showAwesomeFlushbarsucess(
        context,
        "Added to Cart",
        "${product['name']} has been added successfully!",
      );
    } catch (e) {
      print("🔥 Add to Cart Error: $e");
    }
  }

  // ---------------------------------------------------------------------------
  // ⭐ AUTOMATIC LOCATION LOGIC (With Lat/Long)
  // ---------------------------------------------------------------------------
  Future<void> _getCurrentLocation(TextEditingController controller) async {
    setState(() {
      isGettingLocation = true;
    });

    try {
      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }

      // Get Position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Get Address
      List<Placemark> placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        // Construct simple address for display/search
        String locality = place.locality ?? "";
        String subLocality = place.subLocality ?? "";
        String addressText = subLocality.isNotEmpty ? subLocality : locality;

        // Update UI
        controller.text = addressText;

        // ⭐ PASS POSITION to filter function to enable Distance calculation
        await filterByLocation(addressText, userGps: position);
      }
    } catch (e) {
      print("Error getting location: $e");
    } finally {
      if (mounted) {
        setState(() {
          isGettingLocation = false;
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // ⭐ BEAUTIFUL ANIMATED LOCATION DIALOG
  // ---------------------------------------------------------------------------
  Future<void> askLocation(BuildContext context) async {
    TextEditingController locationController = TextEditingController();

    String? result = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black.withOpacity(0.6),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, anim1, anim2) {
        return Container();
      },
      transitionBuilder: (context, anim1, anim2, child) {
        final curvedValue = Curves.elasticOut.transform(anim1.value);

        return Transform.scale(
          scale: curvedValue,
          child: Opacity(
            opacity: anim1.value,
            child: Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(20),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromARGB(255, 128, 94, 223)
                          .withOpacity(0.4),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.deepPurple.withOpacity(0.1),
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: Colors.deepPurple,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        "Set Location",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          fontFamily: "Montserrat",
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        "Filter products by your area",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 25),

                      // --- Stylish Text Field with GPS Button ---
                      StatefulBuilder(builder: (context, setState) {
                        return TextField(
                          controller: locationController,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            hintText: "Eg: kolenchery, malecruz",
                            hintStyle: TextStyle(color: Colors.grey[400]),
                            prefixIcon: const Icon(Icons.search,
                                color: Colors.deepPurple),

                            // ⭐ GPS BUTTON
                            suffixIcon: isGettingLocation
                                ? Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : IconButton(
                                    icon: Icon(Icons.my_location,
                                        color: Colors.blueAccent),
                                    tooltip: "Use Current Location",
                                    onPressed: () async {
                                      // Trigger location fetch
                                      setState(() => isGettingLocation = true);
                                      await _getCurrentLocation(
                                          locationController);
                                      setState(() => isGettingLocation = false);
                                      Navigator.pop(context); // Close dialog after GPS set
                                    },
                                  ),

                            filled: true,
                            fillColor: const Color(0xFFF3F4F6),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(
                                  color: Colors.deepPurple, width: 1.5),
                            ),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 16),
                          ),
                        );
                      }),
                      const SizedBox(height: 25),

                      // --- Buttons ---
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () {
                                // Clear Logic
                                Navigator.pop(context, "CLEAR_ALL");
                              },
                              style: TextButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.close_rounded,
                                      size: 18, color: Colors.red[400]),
                                  const SizedBox(width: 5),
                                  Text("Clear",
                                      style: TextStyle(
                                          color: Colors.red[400],
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF8E2DE2),
                                    Color(0xFF4A00E0)
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.deepPurple.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(15),
                                  onTap: () {
                                    // Manual Search
                                    Navigator.pop(context,
                                        locationController.text.trim());
                                  },
                                  child: const Center(
                                    child: Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 14),
                                      child: Text(
                                        "Apply Filter",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    // Handle Return Value
    if (result == "CLEAR_ALL") {
      filterByLocation(""); // Clears everything
    } else if (result != null && result.isNotEmpty) {
      // Manual entry -> Pass null for GPS so no distance is shown
      filterByLocation(result, userGps: null);
    }
  }

  //---Addproducts to recent---
  Future<void> addToRecent(
      String userId, Map<String, dynamic> productData) async {
    final firestore = FirebaseFirestore.instance;
    String productId = productData["productId"];

    DateTime tenDaysAgo = DateTime.now().subtract(Duration(days: 10));

    final orders = await firestore
        .collection("users")
        .doc(userId)
        .collection("orders")
        .where("productId", isEqualTo: productId)
        .where("timestamp", isGreaterThan: Timestamp.fromDate(tenDaysAgo))
        .get();

    if (orders.docs.isNotEmpty) {
      return;
    }

    await firestore
        .collection("users")
        .doc(userId)
        .collection("recent")
        .doc(productId)
        .set({
      "productId": productId,
      "name": productData["name"],
      "imageUrl": productData["imageUrl"],
      "price": productData["price"],
      "timestamp": Timestamp.now(),
    });
  }

  @override
  Widget build(BuildContext context) {
    MediaQueryData mediaQueryData = MediaQuery.of(context);
    double height = mediaQueryData.size.height;
    double width = mediaQueryData.size.width;

    String searchQuery = searchdata.text.trim().toLowerCase();

    return Scaffold(
        body: Column(
      children: [
        SizedBox(
            height: height * 0.15,
            child: Stack(children: [
              Container(
                color: const Color.fromARGB(255, 167, 150, 214),
                child: Stack(children: [
                  Padding(
                    padding: EdgeInsets.only(
                        top: height * 0.065,
                        left: width * 0.1,
                        right: width * 0.1,
                        bottom: height * 0.01),
                    child: textfieldd(
                        "Search", height, width, searchdata, context),
                  ),
                  Padding(
                    padding:
                        EdgeInsets.only(top: height * 0.072, left: width * 0.9),
                    child: GestureDetector(
                        onTap: () async {
                          // Call the beautiful animated dialog
                          await askLocation(context);
                        },
                        child: Icon(
                          Icons.location_pin,
                          size: height * 0.04,
                          color: isLocationFilterActive
                              ? Colors.red
                              : Colors.black,
                        )),
                  )
                ]),
              ),
              Padding(
                padding:
                    EdgeInsets.only(top: height * 0.07, left: width * 0.02),
                child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Icon(Icons.arrow_back_ios)),
              ),
            ])),

        // 🔥 STREAM BUILDER
        Expanded(
            child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collectionGroup("products")
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(child: Text("No products found"));
            }

            // ⭐ FILTER LOGIC
            var filteredDocs = snapshot.data!.docs.where((doc) {
              var data = doc.data() as Map<String, dynamic>;

              // 1. Name Filter
              String name = (data["name"] ?? "").toString().toLowerCase();
              bool nameMatches = name.contains(searchQuery);

              // 2. Location Filter
              bool locationMatches = true;

              if (isLocationFilterActive) {
                String productShopId = data["shopId"] ?? "";
                locationMatches = allowedShopIds.contains(productShopId);
              }

              // 3. ⭐ Quantity Filter (Hide items with 0 or less quantity)
              int quantity = int.tryParse(data["quantity"].toString()) ?? 0;
              bool hasStock = quantity > 0;

              return nameMatches && locationMatches && hasStock;
            }).toList();

            if (filteredDocs.isEmpty) {
              String displayLocation = selectedLocation ?? "";
              return Center(
                  child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  isLocationFilterActive
                      ? "No matching products in $displayLocation"
                      : "No matching products",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey),
                ),
              ));
            }

            return GridView.builder(
                padding: EdgeInsets.zero,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    mainAxisExtent: height * 0.35,
                    crossAxisCount: 2,
                    crossAxisSpacing: height * 0.01,
                    mainAxisSpacing: width * 0.025),
                itemCount: filteredDocs.length,
                itemBuilder: (context, index) {
                  final data =
                      filteredDocs[index].data() as Map<String, dynamic>;
                  String shopId = data["shopId"];

                  // ⭐ Get Distance String if available
                  String distanceText = _calculateDistance(shopId);

                  // ⭐⭐⭐ CHECK SHOP DELIVERABILITY ASYNC ⭐⭐⭐
                  return FutureBuilder<bool>(
                      future: checkShopDeliverability(shopId),
                      builder: (context, deliverySnapshot) {
                        bool isDeliverable = deliverySnapshot.data ?? true;

                        return Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: height * 0.01),
                          child: Container(
                            height: 50,
                            width: 60,
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(height * 0.02),
                              color: const Color.fromARGB(255, 243, 241, 241),
                            ),
                            child: Stack(
                              children: [
                                // ---------------- BUTTON ----------------
                                Padding(
                                  padding: EdgeInsetsGeometry.only(
                                      top: height * 0.28,
                                      left: width * 0.02,
                                      right: width * 0.02),
                                  child: Container(
                                    child: Center(
                                      child: GestureDetector(
                                        onTap: isDeliverable
                                            ? () {
                                                addToCart(data);
                                              }
                                            : null, // ⭐ DISABLE IF NOT DELIVERABLE
                                        child: Text(
                                          isDeliverable
                                              ? "Add to Cart"
                                              : "Unavailable",
                                          style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white),
                                        ),
                                      ),
                                    ),
                                    height: height * 0.04,
                                    decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                            height * 0.02),
                                        color: isDeliverable
                                            ? Colors.blue
                                            : Colors.grey), // ⭐ GREY IF DISABLED
                                  ),
                                ),

                                // ---------------- TEXT INFO ----------------
                                Padding(
                                  padding: EdgeInsets.only(
                                      top: height * 0.18, left: width * 0.01),
                                  child: SizedBox(
                                    height: height * 0.034,
                                    width: width * 0.425,
                                    child: Container(
                                      decoration: BoxDecoration(
                                          color: Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                              height * 0.008)),
                                      child: Text(
                                        data["name"],
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: "Montserrat",
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.only(
                                      top: height * 0.21, left: width * 0.01),
                                  child: SizedBox(
                                    height: height * 0.06,
                                    width: width * 0.425,
                                    child: Column(
                                      children: [
                                        Text(
                                          "₹ ${data["price"]}",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            fontFamily: "Montserrat",
                                          ),
                                        ),
                                        // ⭐ Show Distance ONLY if string is not empty (GPS Used)
                                        if (distanceText.isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 2.0),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.near_me,
                                                    size: 12,
                                                    color: Colors.blueGrey),
                                                SizedBox(width: 4),
                                                Text(
                                                  distanceText,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.blueGrey,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),

                                // ---------------- IMAGE ----------------
                                Padding(
                                  padding: EdgeInsets.only(
                                      top: height * 0.001, left: width * 0.01),
                                  child: Container(
                                    height: height * 0.17,
                                    width: width * 0.42,
                                    decoration: BoxDecoration(
                                        color: Colors.transparent,
                                        borderRadius: BorderRadius.circular(
                                            height * 0.02)),
                                    child: Center(
                                        child: ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(height * 0.01),
                                      child: Stack(
                                        children: [
                                          GestureDetector(
                                              onTap: () {
                                                addToRecent(
                                                    widget.userId, data);
                                                Navigator.push(context,
                                                    MaterialPageRoute(
                                                        builder: (context) {
                                                  return productshowpage(
                                                    image:
                                                        "${data["imageUrl"]}",
                                                    name: "${data["name"]}",
                                                    description:
                                                        "${data["description"]}",
                                                    userId: widget.userId,
                                                    shopId: shopId,
                                                    productId:
                                                        "${data["productId"]}",
                                                  );
                                                }));
                                              },
                                              child: Image.network(
                                                  "${data["imageUrl"]}")),

                                          // ⭐⭐⭐ OVERLAY IF NOT DELIVERABLE ⭐⭐⭐
                                          if (!isDeliverable)
                                            Container(
                                              color:
                                                  Colors.black.withOpacity(0.6),
                                              child: Center(
                                                child: Text(
                                                  "Not Deliverable",
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                            )
                                        ],
                                      ),
                                    )),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      });
                });
          },
        ))
      ],
    ));
  }
}

//---Textfield---
Widget textfieldd(String text, double height, double width,
    TextEditingController search, BuildContext context) {
  return TextFormField(
    controller: search,
    maxLines: 1,
    decoration: InputDecoration(
        prefixIcon: Icon(Icons.shopping_bag_outlined),
        suffixIcon: Icon(Icons.search),
        fillColor: Colors.deepPurple[100],
        filled: true,
        labelText: "Search",
        focusColor: Colors.amber,
        focusedBorder: OutlineInputBorder(
            borderSide:
                BorderSide(color: Colors.deepPurple, width: height * .002),
            borderRadius: BorderRadius.circular(height * 0.02)),
        enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
                color: const Color.fromARGB(255, 134, 107, 181),
                width: height * .002),
            borderRadius: BorderRadius.circular(height * 0.02))),
  );
}