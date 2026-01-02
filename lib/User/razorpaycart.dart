import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smartpricetracker/flushbar.dart';
import 'package:smartpricetracker/sucess_flushbar.dart';

class ProductPaymentPageCart extends StatefulWidget {
  final String userId;
  final String shopId;
  final String productId;
  final String productName;
  final String productImage;
  final int quantity;
  final int totalPrice;

  const ProductPaymentPageCart({
    super.key,
    required this.userId,
    required this.shopId,
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.quantity,
    required this.totalPrice,
  });

  @override
  State<ProductPaymentPageCart> createState() =>
      _ProductPaymentPageCartState();
}

class _ProductPaymentPageCartState extends State<ProductPaymentPageCart>
    with WidgetsBindingObserver {
  late Razorpay _razorpay;

  bool isClosed = false;
  bool paymentFinished = false;

  // ---------------- SAFE POP ----------------
  void safePop({bool success = false}) {
    if (!mounted || isClosed) return;

    isClosed = true;

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context, success);
      }
    });
  }

  // ---------------- LIFECYCLE ----------------
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // User closed Razorpay WITHOUT payment
      if (!paymentFinished && !isClosed) {
        safePop(success: false); // silently go back to cart
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _razorpay = Razorpay();
    _razorpay.on(
        Razorpay.EVENT_PAYMENT_SUCCESS, handlePaymentSuccess);
    _razorpay.on(
        Razorpay.EVENT_PAYMENT_ERROR, handlePaymentError);
    _razorpay.on(
        Razorpay.EVENT_EXTERNAL_WALLET, handleExternalWallet);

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

  // ---------------- OPEN CHECKOUT ----------------
  void openCheckout(int amount) {
    amount = amount * 100;

    var options = {
      'key': 'rzp_test_1DP5mmOlF5G5ag',
      'amount': amount,
      'name': widget.productName,
      'description': 'Payment for ${widget.productName}',
      'retry': {'enabled': true, 'max_count': 1},
      'prefill': {
        'contact': '9999999999',
        'email': 'test@razorpay.com',
      },
      'external': {'wallets': ['paytm']},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      safePop(success: false);
    }
  }

  // ---------------- PAYMENT SUCCESS ----------------
  void handlePaymentSuccess(PaymentSuccessResponse response) async {
    if (isClosed) return;

    paymentFinished = true;

    if (widget.productId == "cart_checkout") {
      safePop(success: true);
      return;
    }

    final firestore = FirebaseFirestore.instance;
    String saleId = firestore.collection("sales").doc().id;

    final saleData = {
      "saleId": saleId,
      "productId": widget.productId,
      "productName": widget.productName,
      "productImage": widget.productImage,
      "shopId": widget.shopId,
      "userId": widget.userId,
      "quantity": widget.quantity,
      "totalPrice": widget.totalPrice,
      "timestamp": Timestamp.now(),
      "paymentId": response.paymentId,
    };

    try {
      await firestore
          .collection("users")
          .doc(widget.userId)
          .collection("orders")
          .doc(saleId)
          .set(saleData);

      await firestore
          .collection("shops")
          .doc(widget.shopId)
          .collection("sales")
          .doc(saleId)
          .set(saleData);

      DocumentReference productRef = firestore
          .collection("shops")
          .doc(widget.shopId)
          .collection("products")
          .doc(widget.productId);

      await firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(productRef);
        if (!snapshot.exists) return;

        int currentQty =
            int.tryParse(snapshot["quantity"].toString()) ?? 0;
        int newQty = currentQty - widget.quantity;
        transaction.update(
            productRef, {"quantity": newQty < 0 ? 0 : newQty});
      });

      showAwesomeFlushbarsucess(
        context,
        "Payment Successful",
        "Your order has been placed!",
      );

      safePop(success: true);
    } catch (e) {
      safePop(success: false);
    }
  }

  // ---------------- PAYMENT FAILED ----------------
  void handlePaymentError(PaymentFailureResponse response) {
    if (isClosed) return;

    paymentFinished = true;
    safePop(success: false);
  }

  void handleExternalWallet(ExternalWalletResponse response) {
    if (isClosed) return;

    paymentFinished = true;
    safePop(success: false);
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text(
              "Processing Payment...",
              style:
                  TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}