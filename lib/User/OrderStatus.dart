import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class OrderStatusPage extends StatefulWidget {
  final VoidCallback onBackPress; // Callback from parent
  final String userId;

  const OrderStatusPage({super.key, required this.onBackPress, required this.userId});

  @override
  State<OrderStatusPage> createState() => _OrderStatusPageState();
}

class _OrderStatusPageState extends State<OrderStatusPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ⭐ LOGIC: Mark Order as Received (User Confirmation)
  Future<void> _markOrderAsReceived(String orderId, String shopId) async {
    bool? confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Receipt"),
        content: const Text("Have you received this product?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("No")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
            child: const Text("Yes, Received"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final batch = FirebaseFirestore.instance.batch();

      // 1. Update User's Order
      DocumentReference userOrderRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('orders')
          .doc(orderId);
      
      batch.update(userOrderRef, {'deliveryMode': 'delivered'});

      // 2. Update Shop's Sale Record
      if (shopId.isNotEmpty) {
        DocumentReference shopSaleRef = FirebaseFirestore.instance
            .collection('shops')
            .doc(shopId)
            .collection('sales')
            .doc(orderId);
        
        batch.update(shopSaleRef, {'deliveryMode': 'delivered'});
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Order marked as delivered"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: widget.onBackPress, 
        ),
        title: Text(
          "Active Orders",
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.deepPurple,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.deepPurple,
          indicatorWeight: 3,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: "Pickups"),
            Tab(text: "Deliveries"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ---------------- TAB 1: PICKUPS ----------------
          _buildOrderList(height, width, isPickupTab: true),

          // ---------------- TAB 2: DELIVERIES ----------------
          _buildOrderList(height, width, isPickupTab: false),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📦 MAIN LIST BUILDER
  // ---------------------------------------------------------------------------
  Widget _buildOrderList(double height, double width, {required bool isPickupTab}) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('orders')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.deepPurple));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(isPickupTab);
        }

        // ⭐ STRICT FILTER LOGIC
        final allOrders = snapshot.data!.docs;
        final filteredOrders = allOrders.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          String mode = (data['deliveryMode'] ?? "").toString().toLowerCase();

          if (isPickupTab) {
            return mode == 'pickup'; 
          } else {
            return mode == 'delivery';
          }
        }).toList();

        if (filteredOrders.isEmpty) {
          return _buildEmptyState(isPickupTab);
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: filteredOrders.length,
          separatorBuilder: (c, i) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final data = filteredOrders[index].data() as Map<String, dynamic>;
            final orderId = filteredOrders[index].id;
            
            if (isPickupTab) {
              return _buildPickupCard(height, width, data);
            } else {
              return _buildDeliveryCard(height, width, data, orderId);
            }
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 🏪 1. PICKUP CARD UI
  // ---------------------------------------------------------------------------
  Widget _buildPickupCard(double height, double width, Map<String, dynamic> data) {
    String status = data['status'] ?? 'pending';
    bool isPending = status == 'pending';
    String shopId = data['shopId'] ?? '';
    double totalPrice = double.tryParse(data['totalPrice'].toString()) ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatusBadge(status, isPickup: true),
                Text(
                  _formatDate(data['timestamp']),
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const Divider(height: 24),
            _buildProductRow(data),
            const SizedBox(height: 16),

            FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('shops')
                  .doc(shopId)
                  .collection('locationdetails')
                  .doc('current')
                  .get(),
              builder: (context, snapshot) {
                String locationText = "Loading location...";
                if (snapshot.hasData && snapshot.data!.exists) {
                  var locData = snapshot.data!.data() as Map<String, dynamic>;
                  locationText = locData['preciseLocation'] ?? "Location unavailable";
                } else if (snapshot.connectionState == ConnectionState.done) {
                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance.collection('shops').doc(shopId).get(),
                    builder: (ctx, parentSnap) {
                      if(parentSnap.hasData && parentSnap.data!.exists) {
                         var parentData = parentSnap.data!.data() as Map<String, dynamic>;
                         var info = parentData['shopInfo'] as Map<String, dynamic>?;
                         locationText = info?['location'] ?? "Location unavailable";
                      } else {
                        locationText = "Location unavailable";
                      }
                      return _locationWidget(locationText);
                    }
                  );
                }
                return _locationWidget(locationText);
              },
            ),

            const SizedBox(height: 12),
            if (isPending)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade100)
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: Colors.orange),
                    const SizedBox(width: 8),
                    Text("Pay at Store: ₹$totalPrice", 
                      style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.orange[800])
                    ),
                  ],
                ),
              )
            else 
              Row(
                children: [
                  const Icon(Icons.check_circle, size: 18, color: Colors.green),
                  const SizedBox(width: 5),
                  Text("Paid: ₹$totalPrice", 
                    style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.green[800])
                  ),
                ],
              )
          ],
        ),
      ),
    );
  }

  Widget _locationWidget(String location) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.location_on, color: Colors.redAccent, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Pickup Location:", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              Text(location, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 🚚 2. DELIVERY CARD UI (Updated)
  // ---------------------------------------------------------------------------
  Widget _buildDeliveryCard(double height, double width, Map<String, dynamic> data, String orderId) {
    String status = (data['status'] ?? 'pending').toLowerCase();
    String paymentMethod = data['paymentMethod'] ?? 'COD';
    String distance = data['distance'] ?? '';
    String shopId = data['shopId'] ?? '';

    // Check if the order is Paid (either explicitly 'paid' or via 'Razorpay'/'Online')
    bool isPaid = status == 'paid' || 
                  paymentMethod.toLowerCase() == 'razorpay' || 
                  paymentMethod.toLowerCase() == 'online';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatusBadge(status, isPickup: false),
                Text(
                  _formatDate(data['timestamp']),
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            const Divider(height: 24),

            // Product Details
            _buildProductRow(data),

            const SizedBox(height: 16),

            // Delivery Info Grid
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FD),
                borderRadius: BorderRadius.circular(12)
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Payment Method", style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.payment, size: 14, color: Colors.grey[800]),
                          const SizedBox(width: 4),
                          Text(paymentMethod, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                  ),
                  if(distance.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("Distance", style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(distance, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),

            // ⭐ NEW: Received Button for Paid Orders
            if (isPaid) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton.icon(
                  onPressed: () => _markOrderAsReceived(orderId, shopId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                    "Product Received",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🛠 HELPER WIDGETS
  // ---------------------------------------------------------------------------

  Widget _buildProductRow(Map<String, dynamic> data) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            data['productImage'] ?? '',
            height: 70,
            width: 70,
            fit: BoxFit.cover,
            errorBuilder: (c, o, s) => Container(height: 70, width: 70, color: Colors.grey[200]),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data['productName'] ?? 'Product',
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                "Qty: ${data['quantity']}",
                style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
        Text(
          "₹${data['totalPrice']}",
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepPurple),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status, {required bool isPickup}) {
    Color bg;
    Color text;
    String label;

    String s = status.toLowerCase();

    if (s == 'paid') {
      bg = Colors.green.shade50;
      text = Colors.green.shade800;
      label = isPickup ? "Ready for Pickup" : "Paid";
    } else if (s == 'pending') {
      bg = Colors.orange.shade50;
      text = Colors.orange.shade800;
      label = "Pending";
    } else {
      bg = Colors.blue.shade50;
      text = Colors.blue.shade800;
      label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold, color: text),
      ),
    );
  }

  Widget _buildEmptyState(bool isPickup) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isPickup ? Icons.storefront : Icons.local_shipping_outlined,
            size: 60,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 10),
          Text(
            isPickup ? "No Active Pickups" : "No Active Deliveries",
            style: GoogleFonts.poppins(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return "";
    return DateFormat('dd MMM yyyy').format(timestamp.toDate());
  }
}