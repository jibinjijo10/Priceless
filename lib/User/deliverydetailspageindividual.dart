import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:smartpricetracker/User/razorpay.dart'; 
import 'package:smartpricetracker/flushbar.dart';
import 'package:smartpricetracker/sucess_flushbar.dart'; // Assuming you have this for success messages

class DeliveryDetailsPage extends StatefulWidget {
  final String userId;
  final String shopId;
  final String productId;
  final String productName;
  final String productImage;
  final int quantity;
  final int itemTotal;

  const DeliveryDetailsPage({
    super.key,
    required this.userId,
    required this.shopId,
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.quantity,
    required this.itemTotal,
  });

  @override
  State<DeliveryDetailsPage> createState() => _DeliveryDetailsPageState();
}

class _DeliveryDetailsPageState extends State<DeliveryDetailsPage> {
  // Logic State
  String _selectedMode = "pickup"; // 'pickup' or 'delivery'
  String _paymentMethod = "online"; // 'online' or 'cod' (NEW)
  bool _isLoading = true;
  bool _isCalculated = false;

  // Delivery Data
  String _userAddress = "Tap 'Locate Me' to set address";
  double _deliveryCharge = 0;
  String _distanceText = "0 km";
  
  // Shop Data
  String _shopName = "Shop";
  String _shopLocation = ""; 
  String _shopPreciseLocation = ""; 
  
  bool _homeDeliveryEnabled = false;
  bool _storePickupEnabled = false;
  double _chargePerKm = 0;
  double _maxDistance = 0;

  @override
  void initState() {
    super.initState();
    _fetchShopDetailsAndConfig();
  }

  // --- 1. Fetch Shop Details & Config ---
  Future<void> _fetchShopDetailsAndConfig() async {
    try {
      final firestore = FirebaseFirestore.instance;

      var shopDoc = await firestore.collection('shops').doc(widget.shopId).get();
      if (shopDoc.exists) {
        var info = shopDoc.data()?['shopInfo'] ?? {};
        _shopName = info['name'] ?? "Shop";
        _shopLocation = info['location'] ?? "";
      }

      var locDetailsSnap = await firestore
          .collection('shops')
          .doc(widget.shopId)
          .collection('locationdetails')
          .doc('current')
          .get();

      if (locDetailsSnap.exists) {
        _shopPreciseLocation = locDetailsSnap.data()?['preciseLocation'] ?? "";
      }

      var configSnap = await firestore
          .collection('shops')
          .doc(widget.shopId)
          .collection('delivery')
          .doc('config')
          .get();

      if (configSnap.exists) {
        var data = configSnap.data()!;
        setState(() {
          _homeDeliveryEnabled = data['isHomeDeliveryEnabled'] ?? false;
          _storePickupEnabled = data['isStorePickupEnabled'] ?? false;
          _chargePerKm = (data['chargePerKm'] ?? 0).toDouble();
          _maxDistance = (data['maxDeliveryDistance'] ?? 0).toDouble();

          // Default selection logic
          if (!_storePickupEnabled && _homeDeliveryEnabled) {
            _selectedMode = "delivery";
          } else if (_storePickupEnabled) {
            _selectedMode = "pickup";
          }
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error fetching shop data: $e");
      setState(() => _isLoading = false);
    }
  }

  // --- 2. Core Calculation Logic ---
  Future<void> _performCalculation(double userLat, double userLng, String addressLabel) async {
    try {
      String targetAddress = _shopPreciseLocation.isNotEmpty ? _shopPreciseLocation : _shopLocation;
      if (targetAddress.isEmpty) throw "Shop location not set by owner.";
      
      List<Location> shopCoords = await locationFromAddress(targetAddress);
      if (shopCoords.isEmpty) throw "Could not locate shop: $targetAddress";

      double shopLat = shopCoords.first.latitude;
      double shopLng = shopCoords.first.longitude;

      double distMeters = Geolocator.distanceBetween(
        userLat, userLng, shopLat, shopLng
      );
      double distKm = distMeters / 1000;

      if (distKm > _maxDistance) {
        showAwesomeFlushbar(context, "Too Far", "Address is outside delivery range ($distKm km).");
        setState(() {
          _isLoading = false;
          _deliveryCharge = 0;
          _isCalculated = false;
          _distanceText = "${distKm.toStringAsFixed(1)} km";
          _userAddress = addressLabel; 
        });
        return;
      }

      double cost = distKm * _chargePerKm;
      if (cost < 10) cost = 10; 

      setState(() {
        _userAddress = addressLabel;
        _distanceText = "${distKm.toStringAsFixed(1)} km";
        _deliveryCharge = cost;
        _isCalculated = true;
        _isLoading = false;
      });

    } catch (e) {
      setState(() => _isLoading = false);
      showAwesomeFlushbar(context, "Error", e.toString());
    }
  }

  // --- 3. Calculate via GPS ---
  Future<void> _calculateDeliveryCostGPS() async {
    setState(() => _isLoading = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw "Permissions denied";
      }

      Position userPos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      
      List<Placemark> placemarks = await placemarkFromCoordinates(userPos.latitude, userPos.longitude);
      String addr = "Unknown Location";
      if(placemarks.isNotEmpty) {
        addr = "${placemarks[0].locality}, ${placemarks[0].subLocality}, ${placemarks[0].postalCode}";
      }

      await _performCalculation(userPos.latitude, userPos.longitude, addr);

    } catch (e) {
      setState(() => _isLoading = false);
      showAwesomeFlushbar(context, "Error", e.toString());
    }
  }

  // --- 4. Calculate via Manual Text Address ---
  Future<void> _calculateDeliveryCostManual(String textAddress) async {
    setState(() => _isLoading = true);
    try {
      List<Location> locations = await locationFromAddress(textAddress);
      if (locations.isNotEmpty) {
        Location loc = locations.first;
        await _performCalculation(loc.latitude, loc.longitude, textAddress);
      } else {
        throw "Could not find location for '$textAddress'";
      }
    } catch (e) {
      setState(() => _isLoading = false);
      showAwesomeFlushbar(context, "Address Not Found", "Please check spelling or try a nearby landmark.");
    }
  }

  // --- 5. Show Manual Address Input Dialog ---
  void _showAddressDialog() {
    TextEditingController _controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Enter Delivery Address"),
        content: TextField(
          controller: _controller,
          decoration: const InputDecoration(
            hintText: "e.g. Kolenchery, Ernakulam",
            border: OutlineInputBorder()
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (_controller.text.isNotEmpty) {
                _calculateDeliveryCostManual(_controller.text);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
            child: const Text("Set Location"),
          )
        ],
      )
    );
  }

  // --- 6. Handle COD Order Placement (Writes directly to Firestore) ---
  Future<void> _placeCODOrder(int grandTotal, int deliveryCost) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator(color: Colors.deepPurple)),
    );

    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();
      final String saleId = firestore.collection("sales").doc().id;
      final Timestamp timestamp = Timestamp.now();

      final Map<String, dynamic> saleData = {
        "saleId": saleId,
        "shopId": widget.shopId,
        "buyerId": widget.userId,
        "productId": widget.productId,
        "productName": widget.productName,
        "productImage": widget.productImage,
        "quantity": widget.quantity,
        "pricePerUnit": (widget.itemTotal / widget.quantity).round(),
        "totalPrice": grandTotal,
        "deliveryCharge": deliveryCost,
        "deliveryMode": _selectedMode,
        "distance": _selectedMode == 'delivery' ? _distanceText : "Store Pickup",
        "timestamp": timestamp,
        "status": "pending", // Pending status for COD
        "paymentMethod": "Cash on Delivery",
        "pickupStatus": _selectedMode == 'pickup' ? false : null,
      };

      // 1. Write to Shops Collection
      DocumentReference shopSaleRef = firestore.collection("shops").doc(widget.shopId).collection("sales").doc(saleId);
      batch.set(shopSaleRef, saleData);

      // 2. Write to Users Collection
      DocumentReference userOrderRef = firestore.collection("users").doc(widget.userId).collection("orders").doc(saleId);
      batch.set(userOrderRef, saleData);

      // 3. Update Inventory
      DocumentReference productRef = firestore.collection("shops").doc(widget.shopId).collection("products").doc(widget.productId);
      batch.update(productRef, {"quantity": FieldValue.increment(-widget.quantity)});

      await batch.commit();

      Navigator.pop(context); // Close Loader
      
      // Show Success
      if (mounted) {
         // Assuming you have a success flushbar or you can use showAwesomeFlushbar with green color
         showAwesomeFlushbarsucess(context, "Order Placed", "Your COD order has been placed successfully!");
         // Delay to let user read message then pop
         await Future.delayed(const Duration(seconds: 2));
         Navigator.pop(context); // Go back to product page
      }

    } catch (e) {
      Navigator.pop(context); // Close Loader
      showAwesomeFlushbar(context, "Error", "Failed to place order: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    // Basic scaling factors based on screen width
    final size = MediaQuery.of(context).size;
    final double padding = size.width * 0.05; // 5% padding
    final double titleSize = size.width * 0.045;
    
    int finalDeliveryCost = _selectedMode == 'delivery' ? _deliveryCharge.round() : 0;
    int grandTotal = widget.itemTotal + finalDeliveryCost;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Delivery Options"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading && _shopName == "Shop" 
            ? const Center(child: CircularProgressIndicator(color: Colors.deepPurple))
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(padding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // --- Product Summary Card ---
                          Container(
                            padding: EdgeInsets.all(padding * 0.5),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    widget.productImage, 
                                    height: size.width * 0.18, 
                                    width: size.width * 0.18, 
                                    fit: BoxFit.cover
                                  ),
                                ),
                                SizedBox(width: padding),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.productName, 
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: titleSize),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        "Qty: ${widget.quantity}  |  ₹ ${widget.itemTotal}", 
                                        style: TextStyle(color: Colors.grey[700], fontSize: titleSize * 0.85)
                                      ),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ),
                          const SizedBox(height: 25),

                          // --- Mode Selection ---
                          Text("Select Delivery Mode", style: TextStyle(fontWeight: FontWeight.bold, fontSize: titleSize)),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              if (_storePickupEnabled)
                                Expanded(
                                  child: _buildSelectableCard(
                                    icon: Icons.store,
                                    title: "Store Pickup",
                                    subtitle: "Free",
                                    isSelected: _selectedMode == 'pickup',
                                    onTap: () => setState(() => _selectedMode = 'pickup'),
                                  ),
                                ),
                              if (_storePickupEnabled && _homeDeliveryEnabled) SizedBox(width: padding),
                              if (_homeDeliveryEnabled)
                                Expanded(
                                  child: _buildSelectableCard(
                                    icon: Icons.local_shipping,
                                    title: "Home Delivery",
                                    subtitle: "Charges apply",
                                    isSelected: _selectedMode == 'delivery',
                                    onTap: () {
                                      setState(() => _selectedMode = 'delivery');
                                      if (!_isCalculated) _calculateDeliveryCostGPS();
                                    },
                                  ),
                                ),
                            ],
                          ),

                          const SizedBox(height: 25),

                          // --- Dynamic Address/Info Content ---
                          if (_selectedMode == 'pickup')
                            _buildInfoContainer(
                              color: Colors.orange.shade50,
                              borderColor: Colors.orange.shade200,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Pickup Location:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                                  const SizedBox(height: 8),
                                  Text(_shopName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: titleSize)),
                                  const SizedBox(height: 4),
                                  Text(
                                    _shopPreciseLocation.isNotEmpty ? _shopPreciseLocation : (_shopLocation.isNotEmpty ? _shopLocation : "Address not available"), 
                                    style: const TextStyle(color: Colors.black87, height: 1.3),
                                  ),
                                ],
                              ),
                            )
                          else // Delivery Mode
                            _buildInfoContainer(
                              color: Colors.white,
                              borderColor: Colors.grey.shade200,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 2),
                                        child: Icon(Icons.location_on, color: Colors.red, size: 20),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: InkWell(
                                          onTap: _showAddressDialog, 
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text("Deliver To (Tap to Edit):", style: TextStyle(fontSize: 12, color: Colors.grey)),
                                              const SizedBox(height: 4),
                                              Text(_userAddress, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: _showAddressDialog, 
                                        icon: const Icon(Icons.edit, size: 20, color: Colors.deepPurple),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      )
                                    ],
                                  ),
                                  const SizedBox(height: 15),
                                  if (_isLoading)
                                    const Center(child: Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: CircularProgressIndicator(),
                                    ))
                                  else
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text("Distance: $_distanceText", style: const TextStyle(fontWeight: FontWeight.bold)),
                                        ElevatedButton.icon(
                                          onPressed: _calculateDeliveryCostGPS,
                                          icon: const Icon(Icons.my_location, size: 16),
                                          label: const Text("Use GPS"),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.deepPurple, 
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            textStyle: const TextStyle(fontSize: 13)
                                          ),
                                        )
                                      ],
                                    )
                                ],
                              ),
                            ),
                          
                          const SizedBox(height: 25),

                          // --- NEW: Payment Method Selection ---
                          Text("Payment Method", style: TextStyle(fontWeight: FontWeight.bold, fontSize: titleSize)),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(
                                child: _buildSelectableCard(
                                  icon: Icons.payment,
                                  title: "Online",
                                  subtitle: "UPI / Card",
                                  isSelected: _paymentMethod == 'online',
                                  onTap: () => setState(() => _paymentMethod = 'online'),
                                  activeColor: Colors.green
                                ),
                              ),
                              SizedBox(width: padding),
                              Expanded(
                                child: _buildSelectableCard(
                                  icon: Icons.money,
                                  title: "Cash",
                                  subtitle: "On Delivery",
                                  isSelected: _paymentMethod == 'cod',
                                  onTap: () => setState(() => _paymentMethod = 'cod'),
                                  activeColor: Colors.orange
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // --- Footer Bill (Sticky Bottom) ---
                  Container(
                    padding: EdgeInsets.all(padding),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, -5))]
                    ),
                    child: SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildBillRow("Item Total", "₹ ${widget.itemTotal}"),
                          const SizedBox(height: 8),
                          _buildBillRow(
                            "Delivery Charges", 
                            _selectedMode == 'pickup' ? "Free" : "₹ $finalDeliveryCost",
                            valueColor: _selectedMode == 'pickup' ? Colors.green : Colors.black
                          ),
                          const Divider(height: 24),
                          _buildBillRow("Grand Total", "₹ $grandTotal", isBold: true, fontSize: 18),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () {
                                if (_selectedMode == 'delivery' && !_isCalculated) {
                                  showAwesomeFlushbar(context, "Location Needed", "Please set delivery location.");
                                  return;
                                }

                                if (_paymentMethod == 'cod') {
                                  // Call COD logic directly
                                  _placeCODOrder(grandTotal, finalDeliveryCost);
                                } else {
                                  // Go to Payment Page for Online
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductPaymentPage(
                                        userId: widget.userId,
                                        shopId: widget.shopId,
                                        productId: widget.productId,
                                        productName: widget.productName,
                                        productImage: widget.productImage,
                                        quantity: widget.quantity,
                                        totalPrice: grandTotal,
                                        deliveryMode: _selectedMode,
                                        deliveryCharge: finalDeliveryCost,
                                        distance: _selectedMode == 'delivery' ? _distanceText : "Store Pickup",
                                      ),
                                    ),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 5
                              ),
                              child: Text(
                                _paymentMethod == 'cod' ? "Place Order" : "Proceed to Pay ₹ $grandTotal", 
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                  )
                ],
              ),
      ),
    );
  }

  // --- Helper Widgets ---

  // Refactored to handle Color variations
  Widget _buildSelectableCard({
    required IconData icon, 
    required String title, 
    required String subtitle, 
    required bool isSelected, 
    required VoidCallback onTap,
    Color activeColor = Colors.deepPurple
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withOpacity(0.08) : Colors.white,
          border: Border.all(color: isSelected ? activeColor : Colors.grey.shade300, width: isSelected ? 2 : 1),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected ? [BoxShadow(color: activeColor.withOpacity(0.1), blurRadius: 8)] : []
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? activeColor : Colors.grey[600], size: 28),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? activeColor : Colors.black87)),
            Text(subtitle, style: TextStyle(fontSize: 11, color: isSelected ? activeColor.withOpacity(0.7) : Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoContainer({required Widget child, required Color color, required Color borderColor}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5)]
      ),
      child: child,
    );
  }

  Widget _buildBillRow(String label, String value, {bool isBold = false, double fontSize = 14, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: Colors.grey[800])),
        Text(value, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: valueColor ?? (isBold ? Colors.deepPurple : Colors.black))),
      ],
    );
  }
}