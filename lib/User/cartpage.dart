import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart'; 
import 'package:geocoding/geocoding.dart'; 
import 'package:smartpricetracker/User/razorpay.dart'; 
import 'package:smartpricetracker/User/razorpaycart.dart';
import 'package:smartpricetracker/flushbar.dart';
import 'package:smartpricetracker/sucess_flushbar.dart';

class CartPage extends StatefulWidget {
  final String userId;

  const CartPage({super.key, required this.userId});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  int totalProductPrice = 0;
  int totalDeliveryCharge = 0;
  int totalItems = 0;

  // ⭐ Delivery & Location State
  bool _isDataValidated = false; 
  String _selectedDeliveryMode = "pickup"; // 'pickup' or 'delivery'
  
  // ⭐ Payment Method State
  String _selectedPaymentMethod = "online"; // 'online' or 'cod'
  
  Map<String, double> _deliveryChargesMap = {}; 
  Map<String, String> _distanceMap = {}; 
  
  // ⭐ Availability Maps
  Map<String, bool> _pickupAllowed = {};
  Map<String, bool> _deliveryAllowed = {};

  bool _isLoadingDelivery = false;

  // ⭐ Selected Location for Delivery
  String _deliveryAddress = "Current Location";
  Position? _deliveryPosition; 

  static const double referenceWidth = 400.0;

  // ⭐ RESPONSIVE SCALING LOGIC
  double _scale(double value, double screenWidth) {
    if (screenWidth == 0) return value;
    double calcWidth = screenWidth > 600 ? 600 : screenWidth;
    final scaleFactor = calcWidth / referenceWidth;
    final safeScaleFactor = scaleFactor.clamp(0.8, 1.2); 
    return value * safeScaleFactor;
  }

  // ------------------ LOCATION HELPERS ------------------
  Future<void> _getCurrentGPSLocation() async {
    setState(() => _isLoadingDelivery = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw "Permissions denied";
      }

      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      
      List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
      String newAddress = "Unknown Location";
      if(placemarks.isNotEmpty) {
        newAddress = "${placemarks[0].locality}, ${placemarks[0].subLocality}";
      }

      setState(() {
        _deliveryPosition = position;
        _deliveryAddress = newAddress;
        _isLoadingDelivery = false;
      });

    } catch (e) {
      setState(() => _isLoadingDelivery = false);
      showAwesomeFlushbar(context, "Error", e.toString());
    }
  }

  Future<void> _getLocationFromAddress(String address) async {
    setState(() => _isLoadingDelivery = true);
    try {
      List<Location> locations = await locationFromAddress(address);
      if (locations.isNotEmpty) {
        Location loc = locations.first;
        setState(() {
          _deliveryPosition = Position(
            longitude: loc.longitude,
            latitude: loc.latitude,
            timestamp: DateTime.now(),
            accuracy: 0,
            altitude: 0,
            heading: 0,
            speed: 0,
            speedAccuracy: 0, 
            altitudeAccuracy: 0, 
            headingAccuracy: 0
          );
          _deliveryAddress = address;
          _isLoadingDelivery = false;
        });
      }
    } catch (e) {
      setState(() => _isLoadingDelivery = false);
      showAwesomeFlushbar(context, "Address Not Found", "Could not find location for '$address'");
    }
  }

  void _showLocationDialog(List<QueryDocumentSnapshot> docs) {
    TextEditingController locController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Select Delivery Location"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: locController,
                decoration: InputDecoration(
                  hintText: "Enter Address (e.g. Kolenchery)",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.my_location, color: Colors.blue),
                    onPressed: () async {
                      Navigator.pop(context);
                      await _getCurrentGPSLocation();
                      if (_selectedDeliveryMode == 'delivery') _validateAndCalculateCosts(docs);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text("Tap the icon to use GPS or type an address.", style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                if (locController.text.isNotEmpty) {
                  await _getLocationFromAddress(locController.text);
                  if (_selectedDeliveryMode == 'delivery') _validateAndCalculateCosts(docs);
                }
              },
              child: const Text("Set Location"),
            )
          ],
        );
      },
    );
  }

  // ------------------ VALIDATION & CALCULATION LOGIC ------------------
  Future<void> _validateAndCalculateCosts(List<QueryDocumentSnapshot> cartDocs) async {
    if (_selectedDeliveryMode == 'delivery' && _deliveryPosition == null) {
      await _getCurrentGPSLocation();
      if (_deliveryPosition == null) return; 
    }

    setState(() {
      _isLoadingDelivery = true;
      _deliveryChargesMap.clear();
      _distanceMap.clear();
      _pickupAllowed.clear();
      _deliveryAllowed.clear();
      totalDeliveryCharge = 0;
    });

    try {
      double tempTotalDelivery = 0;

      for (var doc in cartDocs) {
        final data = doc.data() as Map<String, dynamic>;
        String shopId = data["shopId"] ?? "";

        if (shopId.isEmpty) continue;

        var configSnap = await FirebaseFirestore.instance.collection('shops').doc(shopId).collection('delivery').doc('config').get();
        
        DocumentSnapshot? locationSnap;
        if (_selectedDeliveryMode == 'delivery') {
           locationSnap = await FirebaseFirestore.instance.collection('shops').doc(shopId).collection('locationdetails').doc('current').get();
        }

        if (configSnap.exists) {
          var config = configSnap.data()!;
          bool homeDeliveryEnabled = config['isHomeDeliveryEnabled'] ?? false;
          bool storePickupEnabled = config['isStorePickupEnabled'] ?? false;

          _pickupAllowed[doc.id] = storePickupEnabled;
          _deliveryAllowed[doc.id] = homeDeliveryEnabled;

          if (!homeDeliveryEnabled && !storePickupEnabled) {
             await FirebaseFirestore.instance.collection("users").doc(widget.userId).collection("cart").doc(doc.id).delete();
             if (mounted) {
               showAwesomeFlushbar(context, "Item Removed", "${data['name']} is no longer available.");
             }
             continue; 
          }

          if (_selectedDeliveryMode == 'delivery') {
            if (!homeDeliveryEnabled) continue; 

            if (locationSnap != null && locationSnap.exists) {
              var locData = locationSnap.data() as Map<String, dynamic>;
              double chargePerKm = (config['chargePerKm'] ?? 0).toDouble();
              double maxDist = (config['maxDeliveryDistance'] ?? 0).toDouble();

              double shopLat = (locData['latitude'] ?? 0).toDouble();
              double shopLong = (locData['longitude'] ?? 0).toDouble();

              double distanceInMeters = Geolocator.distanceBetween(
                _deliveryPosition!.latitude,
                _deliveryPosition!.longitude,
                shopLat,
                shopLong,
              );
              double distanceInKm = distanceInMeters / 1000;

              if (distanceInKm > maxDist) {
                await FirebaseFirestore.instance.collection("users").doc(widget.userId).collection("cart").doc(doc.id).delete();
                if (mounted) {
                  showAwesomeFlushbar(context, "Item Removed", "${data['name']} is too far for delivery.");
                }
                continue; 
              }

              double cost = distanceInKm * chargePerKm;
              if (cost < 10) cost = 10; 

              _deliveryChargesMap[doc.id] = cost;
              _distanceMap[doc.id] = "${distanceInKm.toStringAsFixed(1)} km";
              tempTotalDelivery += cost;
            }
          }
        }
      }

      setState(() {
        totalDeliveryCharge = tempTotalDelivery.round();
        _isDataValidated = true;
        _isLoadingDelivery = false;
      });

    } catch (e) {
      setState(() => _isLoadingDelivery = false);
      showAwesomeFlushbar(context, "Error", "Validation failed: $e");
    }
  }

  // ------------------ DISTRIBUTE SALES (Process Order) ------------------
  Future<void> _processOrder(List<QueryDocumentSnapshot> cartDocs, {required String paymentMethod, required String paymentStatus}) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator(color: Colors.deepPurple)),
    );

    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch(); 
      final timestamp = Timestamp.now(); 

      for (var doc in cartDocs) {
        final data = doc.data() as Map<String, dynamic>;
        
        String shopId = data["shopId"]; 
        String productId = data["productId"];
        
        int pricePerUnit = int.tryParse(data["price"].toString()) ?? 0;
        int qty = int.tryParse(data["quantity"].toString()) ?? 1;
        int totalItemPrice = pricePerUnit * qty;

        int deliveryCost = 0;
        String distanceStr = "0 km";

        if (_selectedDeliveryMode == 'delivery') {
           if (_deliveryChargesMap.containsKey(doc.id)) {
             deliveryCost = _deliveryChargesMap[doc.id]!.round();
             distanceStr = _distanceMap[doc.id] ?? "0 km";
           }
        } else {
          distanceStr = "Store Pickup";
        }

        String saleId = firestore.collection("sales").doc().id; 

        final Map<String, dynamic> saleData = {
          "saleId": saleId,
          "shopId": shopId,
          "buyerId": widget.userId,
          "productId": productId,
          "productName": data["name"],
          "productImage": data["imageUrl"],
          "quantity": qty,
          "pricePerUnit": pricePerUnit,
          "totalPrice": totalItemPrice + deliveryCost, 
          "deliveryCharge": deliveryCost,
          "deliveryMode": _selectedDeliveryMode, 
          "distance": distanceStr, 
          "timestamp": timestamp,
          "status": paymentStatus, 
          "paymentMethod": paymentMethod 
        };

        if (_selectedDeliveryMode == 'pickup') {
          saleData["pickupStatus"] = false;
        }

        DocumentReference shopSaleRef = firestore.collection("shops").doc(shopId).collection("sales").doc(saleId);
        batch.set(shopSaleRef, saleData);

        DocumentReference userOrderRef = firestore.collection("users").doc(widget.userId).collection("orders").doc(saleId);
        batch.set(userOrderRef, saleData);

        DocumentReference productRef = firestore.collection("shops").doc(shopId).collection("products").doc(productId);
        batch.update(productRef, {"quantity": FieldValue.increment(-qty)});

        DocumentReference cartRef = firestore.collection("users").doc(widget.userId).collection("cart").doc(doc.id);
        batch.delete(cartRef);
      }

      await batch.commit();
      Navigator.pop(context); 
      showAwesomeFlushbarsucess(context, "Order Successful", "Order processed successfully.");

    } catch (e) {
      Navigator.pop(context); 
      showAwesomeFlushbar(context, "Error", "Failed to process order: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        title: const Text(
          "My Cart",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20, color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final rs = (double value) => _scale(value, screenWidth);
          final imageSize = rs(90);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection("users")
                    .doc(widget.userId)
                    .collection("cart")
                    .orderBy("timestamp", descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: Colors.deepPurple));
                  }

                  final allDocs = snapshot.data!.docs;
                  final visibleDocs = allDocs.where((doc) {
                     if (!_isDataValidated) return true;

                     if (_selectedDeliveryMode == 'pickup') {
                        if (_pickupAllowed.containsKey(doc.id) && _pickupAllowed[doc.id] == false) return false;
                     } else if (_selectedDeliveryMode == 'delivery') {
                        if (_deliveryAllowed.containsKey(doc.id) && _deliveryAllowed[doc.id] == false) return false;
                     }
                     return true;
                  }).toList();

                  if (visibleDocs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.shopping_cart_outlined, size: rs(50), color: Colors.deepPurple.shade300),
                          SizedBox(height: rs(30)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: rs(20)),
                            child: Text(
                              allDocs.isEmpty 
                                ? "Your Cart is Empty" 
                                : "No items available for ${_selectedDeliveryMode == 'pickup' ? 'Store Pickup' : 'Home Delivery'}", 
                              style: TextStyle(fontSize: rs(16), fontWeight: FontWeight.w800, color: Colors.grey[600]),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          if (allDocs.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(top: rs(10)),
                              child: TextButton(
                                onPressed: () {
                                   setState(() {
                                     _selectedDeliveryMode = _selectedDeliveryMode == 'pickup' ? 'delivery' : 'pickup';
                                     _isDataValidated = false; 
                                     totalDeliveryCharge = 0;
                                   });
                                   _validateAndCalculateCosts(allDocs);
                                },
                                child: Text("Try ${_selectedDeliveryMode == 'pickup' ? 'Home Delivery' : 'Store Pickup'}")
                              ),
                            )
                        ],
                      ),
                    );
                  }

                  // ⭐ Calculate Totals (Exclude out of stock from validation if visual only, but safe to include)
                  totalItems = visibleDocs.length;
                  totalProductPrice = 0;
                  double visibleDeliveryCharge = 0; 

                  for (var d in visibleDocs) {
                    int price = int.tryParse(d["price"].toString()) ?? 0;
                    int qty = int.tryParse(d["quantity"].toString()) ?? 1;
                    totalProductPrice += price * qty;
                    
                    if (_selectedDeliveryMode == 'delivery' && _deliveryChargesMap.containsKey(d.id)) {
                      visibleDeliveryCharge += _deliveryChargesMap[d.id]!;
                    }
                  }
                  
                  int finalDeliveryDisplay = visibleDeliveryCharge.round();
                  int finalGrandTotal = totalProductPrice + finalDeliveryDisplay;

                  return Column(
                    children: [
                      Expanded(
                        child: ListView.separated(
                          padding: EdgeInsets.symmetric(horizontal: rs(20), vertical: rs(25)),
                          itemCount: visibleDocs.length,
                          separatorBuilder: (context, index) => SizedBox(height: rs(20)),
                          itemBuilder: (context, index) {
                            final data = visibleDocs[index].data();
                            final productId = data["productId"];
                            final shopId = data["shopId"];
                            final cartDocId = visibleDocs[index].id;

                            int price = int.tryParse(data["price"].toString()) ?? 0;
                            int qty = int.tryParse(data["quantity"].toString()) ?? 1;

                            // ⭐ STREAM LIVE PRODUCT DATA FOR STOCK BADGE ⭐
                            return StreamBuilder<DocumentSnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('shops')
                                  .doc(shopId)
                                  .collection('products')
                                  .doc(productId)
                                  .snapshots(),
                              builder: (context, productSnapshot) {
                                
                                bool isOutOfStock = false;
                                if (productSnapshot.hasData && productSnapshot.data!.exists) {
                                  var productData = productSnapshot.data!.data() as Map<String, dynamic>;
                                  int currentStock = int.tryParse(productData['quantity'].toString()) ?? 0;
                                  if (currentStock < 1) {
                                    isOutOfStock = true;
                                  }
                                }

                                double itemDelivery = 0;
                                String itemDistance = "";
                                
                                if (_isDataValidated && _selectedDeliveryMode == 'delivery') {
                                  itemDelivery = _deliveryChargesMap[cartDocId] ?? 0;
                                  itemDistance = _distanceMap[cartDocId] ?? "";
                                }

                                bool isNoDelivery = itemDistance == "No Delivery Available";
                                bool isErrorState = isNoDelivery;

                                return Container(
                                  padding: EdgeInsets.all(rs(12)),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(rs(24)),
                                    boxShadow: [
                                      BoxShadow(color: Colors.deepPurple.withOpacity(0.08), blurRadius: rs(24), offset: Offset(0, rs(8)))
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          // ⭐ IMAGE WITH OUT OF STOCK OVERLAY
                                          Hero(
                                            tag: productId,
                                            child: Container(
                                              height: imageSize,
                                              width: imageSize,
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(rs(18)),
                                                color: Colors.grey[50],
                                                border: Border.all(color: Colors.grey.shade100),
                                              ),
                                              child: Stack(
                                                children: [
                                                  Positioned.fill(
                                                    child: ClipRRect(
                                                      borderRadius: BorderRadius.circular(rs(18)),
                                                      child: ColorFiltered(
                                                        colorFilter: isOutOfStock 
                                                            ? const ColorFilter.mode(Colors.grey, BlendMode.saturation) 
                                                            : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                                                        child: Image.network(
                                                          data["imageUrl"],
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (context, error, stackTrace) =>
                                                              Icon(Icons.image_not_supported, size: rs(24), color: Colors.grey[300]),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  // ⭐ BADGE
                                                  if (isOutOfStock)
                                                    Container(
                                                      decoration: BoxDecoration(
                                                        color: Colors.black.withOpacity(0.6),
                                                        borderRadius: BorderRadius.circular(rs(18)),
                                                      ),
                                                      child: Center(
                                                        child: Text(
                                                          "SOLD OUT",
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: rs(12),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          SizedBox(width: rs(16)),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        data["name"] ?? "",
                                                        maxLines: 2,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          fontSize: rs(16),
                                                          fontWeight: FontWeight.w700,
                                                          height: 1.2,
                                                          color: isOutOfStock ? Colors.grey : Colors.black87,
                                                          decoration: isOutOfStock ? TextDecoration.lineThrough : null,
                                                        ),
                                                      ),
                                                    ),
                                                    GestureDetector(
                                                      onTap: () => removeFromCart(cartDocId), // Use doc ID for delete
                                                      child: Icon(Icons.close_rounded, size: rs(18), color: Colors.red.shade400),
                                                    ),
                                                  ],
                                                ),
                                                SizedBox(height: rs(8)),
                                                Text(
                                                  "₹ $price",
                                                  style: TextStyle(
                                                      fontSize: rs(18),
                                                      color: isOutOfStock ? Colors.grey : Colors.deepPurple.shade700,
                                                      fontWeight: FontWeight.w800),
                                                ),
                                                SizedBox(height: rs(12)),
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    // ⭐ DISABLE BUTTONS IF STOCK < 1
                                                    isOutOfStock 
                                                    ? Text("Out of Stock", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: rs(14)))
                                                    : Container(
                                                      width: rs(110),
                                                      padding: EdgeInsets.symmetric(vertical: rs(4), horizontal: rs(4)),
                                                      decoration: BoxDecoration(
                                                        color: Colors.grey[50],
                                                        borderRadius: BorderRadius.circular(rs(30)),
                                                        border: Border.all(color: Colors.grey.shade200),
                                                      ),
                                                      child: Row(
                                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                        children: [
                                                          _buildQtyBtn(icon: Icons.remove, onTap: () => updateQuantity(cartDocId, false), isAdd: false, rs: rs),
                                                          Text("$qty", style: TextStyle(fontSize: rs(15), fontWeight: FontWeight.w700, color: Colors.grey[800])),
                                                          _buildQtyBtn(icon: Icons.add, onTap: () => updateQuantity(cartDocId, true), isAdd: true, rs: rs),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_isDataValidated && _selectedDeliveryMode == 'delivery')
                                        Padding(
                                          padding: EdgeInsets.only(top: rs(10)),
                                          child: Container(
                                            padding: EdgeInsets.all(rs(8)),
                                            decoration: BoxDecoration(
                                              color: isErrorState 
                                                  ? Colors.red.withOpacity(0.05)
                                                  : Colors.blue.withOpacity(0.05),
                                              borderRadius: BorderRadius.circular(rs(10))
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Row(
                                                  children: [
                                                    Icon(
                                                      isErrorState ? Icons.error_outline : Icons.location_on, 
                                                      size: rs(14), 
                                                      color: isNoDelivery ? Colors.red : Colors.blue
                                                    ),
                                                    SizedBox(width: 4),
                                                    Text(
                                                      itemDistance, 
                                                      style: TextStyle(
                                                        fontSize: rs(12), 
                                                        color: isNoDelivery ? Colors.red : Colors.blue[800],
                                                        fontWeight: isErrorState ? FontWeight.bold : FontWeight.normal
                                                      )
                                                    ),
                                                  ],
                                                ),
                                                Text(
                                                  isErrorState 
                                                    ? "Unavailable" 
                                                    : "Delivery: +₹${itemDelivery.toStringAsFixed(0)}", 
                                                  style: TextStyle(
                                                    fontSize: rs(12), 
                                                    fontWeight: FontWeight.bold, 
                                                    color: isNoDelivery ? Colors.red : Colors.blue[800]
                                                  )
                                                )
                                              ],
                                            ),
                                          ),
                                        )
                                    ],
                                  ),
                                );
                              }
                            );
                          },
                        ),
                      ),
                      
                      // ------------------ BOTTOM SHEET SUMMARY ------------------
                      Container(
                        padding: EdgeInsets.fromLTRB(rs(25), rs(15), rs(25), rs(35)),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(rs(30))),
                          boxShadow: [
                            BoxShadow(color: Colors.deepPurple.withOpacity(0.15), blurRadius: rs(30), offset: Offset(0, rs(-5))),
                          ],
                        ),
                        child: SingleChildScrollView(
                          child: SafeArea(
                            top: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Location Selector
                                Container(
                                  margin: EdgeInsets.only(bottom: rs(15)),
                                  padding: EdgeInsets.all(rs(10)),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(rs(12))
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.place, color: Colors.deepPurple, size: rs(20)),
                                      SizedBox(width: rs(10)),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text("Deliver to:", style: TextStyle(fontSize: rs(12), color: Colors.grey[600])),
                                            Text(
                                              _deliveryAddress,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: rs(14), fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => _showLocationDialog(allDocs),
                                        child: Text("Change", style: TextStyle(fontSize: rs(13))),
                                      )
                                    ],
                                  ),
                                ),

                                // Delivery Mode Selector
                                Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        onTap: () async {
                                          setState(() => _selectedDeliveryMode = "pickup");
                                          await _validateAndCalculateCosts(allDocs);
                                        },
                                        child: Container(
                                          padding: EdgeInsets.symmetric(vertical: rs(10)),
                                          decoration: BoxDecoration(
                                            color: _selectedDeliveryMode == 'pickup' ? Colors.deepPurple.shade50 : Colors.transparent,
                                            border: Border.all(color: _selectedDeliveryMode == 'pickup' ? Colors.deepPurple : Colors.grey.shade300),
                                            borderRadius: BorderRadius.circular(rs(10))
                                          ),
                                          child: Center(child: Text("Store Pickup", style: TextStyle(fontWeight: FontWeight.bold, fontSize: rs(14), color: _selectedDeliveryMode == 'pickup' ? Colors.deepPurple : Colors.grey))),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: rs(10)),
                                    Expanded(
                                      child: InkWell(
                                        onTap: () async {
                                          setState(() => _selectedDeliveryMode = "delivery");
                                          await _validateAndCalculateCosts(allDocs);
                                        },
                                        child: Container(
                                          padding: EdgeInsets.symmetric(vertical: rs(10)),
                                          decoration: BoxDecoration(
                                            color: _selectedDeliveryMode == 'delivery' ? Colors.deepPurple.shade50 : Colors.transparent,
                                            border: Border.all(color: _selectedDeliveryMode == 'delivery' ? Colors.deepPurple : Colors.grey.shade300),
                                            borderRadius: BorderRadius.circular(rs(10))
                                          ),
                                          child: Center(
                                            child: _isLoadingDelivery 
                                              ? SizedBox(height: rs(16), width: rs(16), child: CircularProgressIndicator(strokeWidth: 2))
                                              : Text("Home Delivery", style: TextStyle(fontWeight: FontWeight.bold, fontSize: rs(14), color: _selectedDeliveryMode == 'delivery' ? Colors.deepPurple : Colors.grey))
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: rs(15)),

                                // Payment Method Selector
                                Text("Payment Method", style: TextStyle(fontSize: rs(14), fontWeight: FontWeight.bold, color: Colors.black87)),
                                SizedBox(height: rs(8)),
                                Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        onTap: () => setState(() => _selectedPaymentMethod = "online"),
                                        child: Container(
                                          padding: EdgeInsets.symmetric(vertical: rs(10)),
                                          decoration: BoxDecoration(
                                            color: _selectedPaymentMethod == 'online' ? Colors.green.shade50 : Colors.transparent,
                                            border: Border.all(color: _selectedPaymentMethod == 'online' ? Colors.green : Colors.grey.shade300),
                                            borderRadius: BorderRadius.circular(rs(10))
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.payment, size: rs(16), color: _selectedPaymentMethod == 'online' ? Colors.green : Colors.grey),
                                              SizedBox(width: rs(5)),
                                              Flexible(child: Text("Online", overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: rs(14), color: _selectedPaymentMethod == 'online' ? Colors.green : Colors.grey))),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: rs(10)),
                                    Expanded(
                                      child: InkWell(
                                        onTap: () => setState(() => _selectedPaymentMethod = "cod"),
                                        child: Container(
                                          padding: EdgeInsets.symmetric(vertical: rs(10)),
                                          decoration: BoxDecoration(
                                            color: _selectedPaymentMethod == 'cod' ? Colors.orange.shade50 : Colors.transparent,
                                            border: Border.all(color: _selectedPaymentMethod == 'cod' ? Colors.orange : Colors.grey.shade300),
                                            borderRadius: BorderRadius.circular(rs(10))
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.money, size: rs(16), color: _selectedPaymentMethod == 'cod' ? Colors.orange : Colors.grey),
                                              SizedBox(width: rs(5)),
                                              Flexible(child: Text("Cash on Delivery", overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: rs(14), color: _selectedPaymentMethod == 'cod' ? Colors.orange : Colors.grey))),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: rs(20)),

                                // Breakdown
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text("Product Total", style: TextStyle(color: Colors.grey[600], fontSize: rs(14))),
                                    Text("₹ $totalProductPrice", style: TextStyle(color: Colors.black87, fontSize: rs(16), fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                SizedBox(height: rs(8)),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text("Delivery Charges", style: TextStyle(color: Colors.grey[600], fontSize: rs(14))),
                                    Text(
                                      _selectedDeliveryMode == 'pickup' ? "Free" : "₹ $finalDeliveryDisplay", 
                                      style: TextStyle(color: _selectedDeliveryMode == 'pickup' ? Colors.green : Colors.black87, fontSize: rs(16), fontWeight: FontWeight.bold)
                                    ),
                                  ],
                                ),
                                Divider(height: rs(24)),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text("Grand Total", style: TextStyle(color: Colors.black87, fontSize: rs(18), fontWeight: FontWeight.w900)),
                                    Text("₹ $finalGrandTotal", style: TextStyle(color: Colors.deepPurple, fontSize: rs(24), fontWeight: FontWeight.w900)),
                                  ],
                                ),
                                SizedBox(height: rs(20)),

                                SizedBox(
                                  width: double.infinity,
                                  height: rs(56),
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.deepPurple,
                                      foregroundColor: Colors.white,
                                      elevation: rs(10),
                                      shadowColor: Colors.deepPurple.withOpacity(0.4),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(rs(18)),
                                      ),
                                    ),
                                    // ⭐ CHANGED: Call _checkStockAndProceed instead of direct checkout
                                    onPressed: () => _checkStockAndProceed(visibleDocs, finalGrandTotal),
                                    child: Text(
                                      _selectedPaymentMethod == 'cod' ? "Place Order (₹ $finalGrandTotal)" : "Pay ₹ $finalGrandTotal",
                                      style: TextStyle(fontSize: rs(18), fontWeight: FontWeight.w700, letterSpacing: rs(0.5)),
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
                },
              ),
            ),
          );
        }
      ),
    );
  }

  // ------------------ HELPER FUNCTIONS ------------------

  Widget _buildQtyBtn({required IconData icon, required VoidCallback onTap, required bool isAdd, required double Function(double) rs}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(rs(30)),
        child: Container(
          width: rs(32),
          height: rs(32),
          decoration: BoxDecoration(
            color: isAdd ? Colors.deepPurple : Colors.white,
            shape: BoxShape.circle,
            boxShadow: isAdd
                ? [BoxShadow(color: Colors.deepPurple.withOpacity(0.4), blurRadius: rs(8), offset: Offset(0, rs(3)))]
                : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: rs(4), offset: Offset(0, rs(2)))],
            border: isAdd ? null : Border.all(color: Colors.grey.shade300),
          ),
          child: Icon(icon, size: rs(16), color: isAdd ? Colors.white : Colors.grey[700]),
        ),
      ),
    );
  }

  // Remove single item (X button)
  Future<void> removeFromCart(String cartDocId) async {
    await FirebaseFirestore.instance.collection("users").doc(widget.userId).collection("cart").doc(cartDocId).delete();
    showAwesomeFlushbar(context, "Removed", "Item removed from cart");
  }

  // Remove multiple items (Batch for Out of Stock)
  Future<void> _removeMultipleItems(List<String> cartDocIds) async {
    WriteBatch batch = FirebaseFirestore.instance.batch();
    for (String id in cartDocIds) {
      DocumentReference ref = FirebaseFirestore.instance.collection("users").doc(widget.userId).collection("cart").doc(id);
      batch.delete(ref);
    }
    await batch.commit();
    showAwesomeFlushbar(context, "Cart Updated", "Out of stock items were removed.");
  }

  Future<void> updateQuantity(String cartDocId, bool increase) async {
    final ref = FirebaseFirestore.instance.collection("users").doc(widget.userId).collection("cart").doc(cartDocId);
    final doc = await ref.get();
    if (!doc.exists) return;
    int qty = int.tryParse(doc["quantity"].toString()) ?? 1;
    if (!increase && qty == 1) {
      showAwesomeFlushbar(context, "Error", "Minimum quantity is 1");
      return;
    }
    await ref.update({"quantity": increase ? qty + 1 : qty - 1});
  }

  // ⭐⭐⭐ NEW: CHECK STOCK BEFORE CHECKOUT ⭐⭐⭐
  void _checkStockAndProceed(List<QueryDocumentSnapshot> docs, int finalTotal) async {
    if (docs.isEmpty) return;

    // Show loading while we check inventory
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator(color: Colors.deepPurple)),
    );

    List<String> outOfStockNames = [];
    List<String> outOfStockIds = [];

    try {
      // Check every item in the current checkout list against live shop inventory
      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        String shopId = data["shopId"];
        String productId = data["productId"];
        
        // Fetch fresh data from Shops collection
        DocumentSnapshot productSnap = await FirebaseFirestore.instance
            .collection('shops')
            .doc(shopId)
            .collection('products')
            .doc(productId)
            .get();

        if (productSnap.exists) {
          int currentStock = int.tryParse(productSnap['quantity'].toString()) ?? 0;
          if (currentStock < 1) {
            outOfStockNames.add(data['name'] ?? "Unknown Item");
            outOfStockIds.add(doc.id); // Cart Doc ID
          }
        } else {
           // Product deleted from shop entirely
           outOfStockNames.add(data['name'] ?? "Unknown Item");
           outOfStockIds.add(doc.id);
        }
      }

      Navigator.pop(context); // Close loading dialog

      // If items found out of stock, show alert and remove them
      if (outOfStockIds.isNotEmpty) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text("Out of Stock"),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("The following items are no longer available and will be removed from your cart:"),
                  const SizedBox(height: 10),
                  ...outOfStockNames.map((name) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("• ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                        Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w500))),
                      ],
                    ),
                  )),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _removeMultipleItems(outOfStockIds);
                },
                child: const Text("OK", style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)),
              )
            ],
          ),
        );
        return; // STOP CHECKOUT HERE
      }

      // If stock is okay, proceed to original checkout logic
      _proceedToCheckoutFinal(docs, finalTotal);

    } catch (e) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      showAwesomeFlushbar(context, "Error", "Failed to check stock: $e");
    }
  }

  // ------------------ PROCEED TO CHECKOUT (Final Stage) ------------------
  void _proceedToCheckoutFinal(List<QueryDocumentSnapshot> docs, int finalTotal) async {
    if (_selectedDeliveryMode == 'delivery' && totalDeliveryCharge == 0 && !_isDataValidated) {
       await _validateAndCalculateCosts(docs);
       finalTotal = totalProductPrice + totalDeliveryCharge;
    }

    if (_selectedPaymentMethod == 'cod') {
      _processOrder(docs, paymentMethod: "Cash on Delivery", paymentStatus: "pending");
      return;
    }

    final firstItem = docs.first.data() as Map<String, dynamic>;

    final bool? paymentSuccess = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductPaymentPageCart(
          userId: widget.userId,
          shopId: firstItem["shopId"] ?? "", 
          productId: "cart_checkout", 
          productName: "Cart Checkout",
          productImage: firstItem["imageUrl"], 
          quantity: totalItems,
          totalPrice: finalTotal,
        ),
      ),
    );

    if (paymentSuccess != true) {
      if (mounted) {
        showAwesomeFlushbar(context, "Payment Unsuccessful", "Payment was cancelled or failed.");
      }
      return; 
    }

    if (mounted) {
      _processOrder(docs, paymentMethod: "Razorpay", paymentStatus: "paid");
    }
  }
}