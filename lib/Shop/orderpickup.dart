import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:smartpricetracker/flushbar.dart'; // Keeping your existing flushbar import

class PickupOrdersPage extends StatefulWidget {
  final String shopId;
  final VoidCallback onBackPress;

  const PickupOrdersPage({
    super.key, 
    required this.shopId,
    required this.onBackPress
  });

  @override
  State<PickupOrdersPage> createState() => _PickupOrdersPageState();
}

class _PickupOrdersPageState extends State<PickupOrdersPage> {
  String shopName = "Loading...";
  String shopLocation = "Loading...";
  String ownerName = "";
  bool isLoadingShop = true;
  
  // 0 = Payment Processing (COD Delivery), 1 = Store Pickup
  int _selectedTab = 0; 

  @override
  void initState() {
    super.initState();
    _fetchShopDetails();
  }

  // --- 1. Fetch Shop Header Details ---
  Future<void> _fetchShopDetails() async {
    try {
      DocumentSnapshot shopDoc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId)
          .get();

      if (shopDoc.exists) {
        final data = shopDoc.data() as Map<String, dynamic>;
        final info = data['shopInfo'] as Map<String, dynamic>? ?? {};

        String displayLoc = info['location'] ?? "Unknown Location";
        
        if (mounted) {
          setState(() {
            shopName = info['name'] ?? "Shop Name";
            shopLocation = displayLoc;
            ownerName = info['ownerName'] ?? "";
            isLoadingShop = false;
          });
        }
      }
    } catch (e) {
      print("Error fetching shop: $e");
      if (mounted) setState(() => isLoadingShop = false);
    }
  }

  // --- 2. Logic to Mark Pickup as Complete ---
  Future<void> _markPickupAsComplete(String saleId, String buyerId, String productName) async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Pickup"),
        content: Text("Has the customer collected $productName?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("No")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
            child: const Text("Yes, Complete"),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    _updateOrderStatus(saleId, buyerId, 'pickupcomplete', true, 'paid');
  }

  // --- 3. Logic to Mark COD Delivery as Complete ---
  Future<void> _markCODDeliveryComplete(String saleId, String buyerId, String productName, int amount) async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Delivery & Payment"),
        content: Text("Have you collected ₹$amount and delivered $productName?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("No")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text("Collected & Delivered"),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    // Change status to 'paid' because cash is collected now
    _updateOrderStatus(saleId, buyerId, 'delivered', false, 'paid'); 
  }

  // Shared Update Function
  Future<void> _updateOrderStatus(String saleId, String buyerId, String newDeliveryMode, bool isPickup, String newStatus) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      // Update Shop Record
      DocumentReference shopSaleRef = firestore.collection('shops').doc(widget.shopId).collection('sales').doc(saleId);
      Map<String, dynamic> updateData = {
        'deliveryMode': newDeliveryMode,
        'status': newStatus, // Ensure status becomes 'paid'
      };
      if(isPickup) updateData['pickupStatus'] = true;
      batch.update(shopSaleRef, updateData);

      // Update User Record
      if (buyerId.isNotEmpty) {
        DocumentReference userOrderRef = firestore.collection('users').doc(buyerId).collection('orders').doc(saleId);
        batch.update(userOrderRef, updateData);
      }

      await batch.commit();
      if (mounted) showAwesomeFlushbar(context, "Success", "Order updated successfully!");

    } catch (e) {
      if (mounted) showAwesomeFlushbar(context, "Error", "Update failed: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double padding = size.width * 0.04;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Orders Management"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => widget.onBackPress(),
        ),
      ),
      body: Column(
        children: [
          // --- Shop Header ---
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(padding, padding, padding, padding + 10),
            decoration: const BoxDecoration(
              color: Colors.deepPurple,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: isLoadingShop 
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shopName, style: TextStyle(fontSize: size.width * 0.06, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 5),
                    Text(shopLocation, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
          ),

          const SizedBox(height: 15),

          // --- Custom Tab Bar ---
          Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
              ),
              child: Row(
                children: [
                  _buildTabButton("Payment Processing", 0),
                  _buildTabButton("Store Pickup", 1),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // --- Orders List ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('shops')
                  .doc(widget.shopId)
                  .collection('sales')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.deepPurple));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _buildEmptyState("No orders found.");
                }

                // --- FILTERING LOGIC ---
                final allSales = snapshot.data!.docs;
                final filteredSales = allSales.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  String mode = data['deliveryMode'] ?? "";
                  String payMethod = data['paymentMethod'] ?? "";
                  String status = data['status'] ?? "";
                  bool pickupStatus = data['pickupStatus'] ?? false;

                  if (_selectedTab == 0) {
                    // TAB 1: Payment Processing
                    // Logic: Delivery Mode is 'delivery' AND Payment is 'Cash on Delivery' AND Status is 'pending'
                    return mode == 'delivery' && payMethod == 'Cash on Delivery' && status == 'pending';
                  } else {
                    // TAB 2: Store Pickup
                    // Logic: Delivery Mode is 'pickup' AND Not yet picked up
                    return mode == 'pickup' && pickupStatus == false;
                  }
                }).toList();

                if (filteredSales.isEmpty) {
                  return _buildEmptyState(_selectedTab == 0 
                      ? "No pending COD deliveries." 
                      : "No pending store pickups.");
                }

                return ListView.separated(
                  padding: EdgeInsets.all(padding),
                  itemCount: filteredSales.length,
                  separatorBuilder: (c, i) => const SizedBox(height: 15),
                  itemBuilder: (context, index) {
                    final data = filteredSales[index].data() as Map<String, dynamic>;
                    final saleId = filteredSales[index].id;
                    
                    return _buildOrderItem(data, saleId);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- Widget: Single Tab Button ---
  Widget _buildTabButton(String text, int index) {
    bool isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? Colors.deepPurple : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[600],
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  // --- Widget: Order Item Card ---
  Widget _buildOrderItem(Map<String, dynamic> data, String saleId) {
    final String productName = data['productName'] ?? "Unknown Product";
    final String imageUrl = data['productImage'] ?? "";
    final int qty = int.tryParse(data['quantity'].toString()) ?? 0;
    final int totalPrice = int.tryParse(data['totalPrice'].toString()) ?? 0;
    final String buyerId = data['buyerId'] ?? "";
    final String paymentMethod = data['paymentMethod'] ?? "";
    final Timestamp? time = data['timestamp'];

    // Date formatting
    String dateStr = "";
    if (time != null) {
      DateTime d = time.toDate();
      dateStr = "${d.day}/${d.month}/${d.year}";
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    imageUrl, height: 80, width: 80, fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => Container(height: 80, width: 80, color: Colors.grey[200], child: const Icon(Icons.image_not_supported)),
                  ),
                ),
                const SizedBox(width: 15),
                
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(productName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(4)),
                            child: Text("Qty: $qty", style: TextStyle(color: Colors.grey[800], fontSize: 12)),
                          ),
                          const Spacer(),
                          Text(dateStr, style: TextStyle(color: Colors.grey[400], fontSize: 11)),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // --- DYNAMIC PRICE / STATUS DISPLAY ---
                      if (_selectedTab == 1) ...[
                        // STORE PICKUP LOGIC
                        if (paymentMethod == "Razorpay")
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(5)),
                            child: const Text("PAID", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                          )
                        else
                          // Cash on Delivery implies Unpaid for Pickup until collected
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(5)),
                            child: Text("Unpaid: ₹$totalPrice", style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.bold, fontSize: 13)),
                          )
                      ] else ...[
                        // PAYMENT PROCESSING (COD Delivery) LOGIC
                        // Always show total price to collect
                         Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(5)),
                            child: Text("Collect: ₹$totalPrice", style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 13)),
                          )
                      ]
                    ],
                  ),
                ),
              ],
            ),
            
            const Divider(height: 25),
            
            // --- ACTION BUTTONS ---
            SizedBox(
              width: double.infinity,
              height: 45,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (_selectedTab == 0) {
                     // Mark Delivery & Collect Cash
                    _markCODDeliveryComplete(saleId, buyerId, productName, totalPrice);
                  } else {
                    // Mark Pickup
                    _markPickupAsComplete(saleId, buyerId, productName);
                  }
                },
                icon: Icon(_selectedTab == 0 ? Icons.local_shipping : Icons.store, size: 20),
                label: Text(_selectedTab == 0 ? "Confirm Delivery & Payment" : "Mark Pickup Complete"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedTab == 0 ? Colors.blue.shade700 : Colors.deepPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 2
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined, size: 60, color: Colors.grey[300]),
          const SizedBox(height: 10),
          Text(message, style: TextStyle(color: Colors.grey[500], fontSize: 16)),
        ],
      ),
    );
  }
}