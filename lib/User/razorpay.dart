import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartpricetracker/flushbar.dart';
import 'package:smartpricetracker/sucess_flushbar.dart';

class ProductPaymentPage extends StatefulWidget {
  final String userId;
  final String shopId;
  final String productId;
  final String productName;
  final String productImage;
  final int quantity;
  final int totalPrice;
  // ⭐ New fields for Delivery Details
  final String deliveryMode;
  final int deliveryCharge;
  final String distance;

  const ProductPaymentPage({
    super.key,
    required this.userId,
    required this.shopId,
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.quantity,
    required this.totalPrice,
    // ⭐ Required in constructor
    required this.deliveryMode,
    required this.deliveryCharge,
    required this.distance,
  });

  @override
  State<ProductPaymentPage> createState() => _ProductPaymentPageState();
}

class _ProductPaymentPageState extends State<ProductPaymentPage>
    with WidgetsBindingObserver {
  late Razorpay _razorpay;
  bool isClosed = false;

  void safePop() {
    if (!mounted || isClosed) return;
    isClosed = true;
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted && Navigator.canPop(context)) {
        // Pop twice to skip DeliveryDetailsPage and go back to Product/Home
        // Check if we can pop twice safely
        Navigator.of(context).pop(); 
        if (Navigator.canPop(context)) {
           Navigator.of(context).pop();
        }
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, handleExternalWallet);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      openCheckout(widget.totalPrice);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _razorpay.clear();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !isClosed) {
      // safePop(); // Commented out to prevent premature exit if app sleeps
    }
  }

  void openCheckout(int amount) {
    amount = amount * 100;
    var options = {
      'key': 'rzp_test_1DP5mmOlF5G5ag',
      'amount': amount,
      'name': widget.productName,
      'description': 'Payment for ${widget.productName}',
      'retry': {'enabled': true, 'max_count': 1},
      'send_sms_hash': true,
      'prefill': {
        'contact': '9999999999',
        'email': 'test@razorpay.com',
      },
      'external': {'wallets': ['paytm']},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      showAwesomeFlushbar(context, "Payment Error", "Cannot open Razorpay.");
      safePop();
    }
  }

  void handlePaymentSuccess(PaymentSuccessResponse response) async {
    if (isClosed) return;

    final firestore = FirebaseFirestore.instance;
    final saleId = firestore.collection("sales").doc().id;

    final saleData = {
      "saleId": saleId,
      "productId": widget.productId,
      "productName": widget.productName,
      "productImage": widget.productImage,
      "shopId": widget.shopId,
      "buyerId": widget.userId, // Standardized to buyerId
      "quantity": widget.quantity,
      "totalPrice": widget.totalPrice,
      "timestamp": Timestamp.now(),
      "paymentId": response.paymentId,
      "status": "paid",
      "paymentMethod": "Razorpay",
      // ⭐ Saving Delivery Details
      "deliveryMode": widget.deliveryMode,
      "deliveryCharge": widget.deliveryCharge,
      "distance": widget.distance,
    };

    // ⭐ Add pickupStatus if applicable
    if (widget.deliveryMode == 'pickup') {
      saleData['pickupStatus'] = false;
    }

    try {
      // 1. User Orders
      await firestore
          .collection("users")
          .doc(widget.userId)
          .collection("orders")
          .doc(saleId)
          .set(saleData);

      // 2. Shop Sales
      await firestore
          .collection("shops")
          .doc(widget.shopId)
          .collection("sales")
          .doc(saleId)
          .set(saleData);

      // 3. Remove from Recent
      await firestore
          .collection("users")
          .doc(widget.userId)
          .collection("recent")
          .doc(widget.productId)
          .delete();

      // 4. Update Inventory
      DocumentReference productRef = firestore
          .collection("shops")
          .doc(widget.shopId)
          .collection("products")
          .doc(widget.productId);

      await firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(productRef);
        if (!snapshot.exists) return;
        int currentQty = int.tryParse(snapshot["quantity"].toString()) ?? 0;
        int newQty = currentQty - widget.quantity;
        transaction.update(productRef, {"quantity": newQty < 0 ? 0 : newQty});
      });

      showAwesomeFlushbarsucess(
        context,
        "Payment Successful",
        "Your order has been placed!",
      );

      safePop();
    } catch (e) {
      showAwesomeFlushbar(context, "Error", "Failed to save order.");
      safePop();
    }
  }

  void handlePaymentError(PaymentFailureResponse response) {
    if (isClosed) return;

    if (response.code == 2) {
      safePop();
      return;
    }

    showAwesomeFlushbar(
      context,
      "Payment Failed",
      "Transaction was not completed.",
    );

    safePop();
  }

  void handleExternalWallet(ExternalWalletResponse response) {
    if (isClosed) return;

    showAwesomeFlushbar(
      context,
      "External Wallet",
      "Wallet used: ${response.walletName}",
    );

    safePop();
  }

  @override
  Widget build(BuildContext context) {
    // Auto go back if stuck (failsafe)
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && !isClosed) {
         // Optional: Add manual cancel button logic here if needed
      }
    });

    return const Scaffold(
      body: Center(
        child: Text(
          "Processing Payment...",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}