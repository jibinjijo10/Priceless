import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:smartpricetracker/Shop/shoppage.dart';
import 'package:smartpricetracker/User/userpageforpriceley.dart';
import 'package:smartpricetracker/flushbar.dart';
import 'package:smartpricetracker/sucess_flushbar.dart';

class prelogReg extends StatefulWidget {
  const prelogReg({super.key});

  @override
  State<prelogReg> createState() => _prelogRegState();
}

class _prelogRegState extends State<prelogReg> {
  final GlobalKey<FormState> _userFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _shopFormKey = GlobalKey<FormState>();

  TextEditingController name = TextEditingController();
  TextEditingController gmail = TextEditingController();
  TextEditingController password = TextEditingController();
  TextEditingController storename = TextEditingController();
  TextEditingController location = TextEditingController();

  BuildContext? loaderContext;

  //────────────────────────────────────────────── LOADER ──────────────────────────────────────────────

  void showGlobalLoader(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      barrierDismissible: false,
      builder: (dialogCtx) {
        loaderContext = dialogCtx;
        return const Center(
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 5,
          ),
        );
      },
    );
  }

  void hideGlobalLoader() {
    if (loaderContext != null && Navigator.canPop(loaderContext!)) {
      Navigator.pop(loaderContext!);
      loaderContext = null;
    }
  }

  //────────────────────────────────────────────── UI START ──────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        height: double.infinity,
        width: double.infinity,
        color: Colors.white,
        child: Stack(
          children: [
            Positioned(
              top: size.height * 0.09,
              left: size.width * 0.34,
              child: Text(
                "Priceley",
                style: TextStyle(
                    color: Colors.deepPurple,
                    fontSize: size.height * 0.03,
                    fontWeight: FontWeight.bold),
              ),
            ),

            Positioned(
              top: size.height * 0.17,
              left: size.height * 0.01,
              right: size.height * 0.01,
              child: LottieBuilder.asset("assets/enterprice.json",
                  height: size.height * 0.4),
            ),

            Positioned(
              top: size.height * 0.64,
              left: size.width * 0.28,
              child: _bigButton(
                "Sign Up",
                Colors.deepPurpleAccent,
                () => _showSignupPopup(context, size.height, size.width),
              ),
            ),

            Positioned(
              top: size.height * 0.74,
              left: size.width * 0.28,
              child: _bigButton(
                "Login",
                Colors.deepPurpleAccent,
                () => _showSignupPopuplogin(context, size.height, size.width),
              ),
            ),
          ],
        ),
      ),
    );
  }

  //────────────────────────────────────────────── BUTTON ──────────────────────────────────────────────

  Widget _bigButton(String txt, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 55,
        width: 180,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
                color: Color.fromARGB(255, 212, 207, 226),
                spreadRadius: 6,
                blurRadius: 4),
          ],
        ),
        child: Center(
          child: Text(
            txt,
            style: const TextStyle(fontSize: 22, color: Colors.white),
          ),
        ),
      ),
    );
  }

  //────────────────────────────────────────────── POPUPS ──────────────────────────────────────────────

  void _showSignupPopup(BuildContext context, double sheight, double swidth) {
    showDialog(
        context: context,
        builder: (ctx) {
          return _accountDialog(
            sheight,
            swidth,
            "Select an Account Type",
            [
              _choice(Icons.person, "Signup as User", () {
                Navigator.pop(ctx);
                bottomsheetUser(context, "Signup as User", "Signup",
                    "Already have an account? Login.", "Usersignup");
              }),
              _choice(Icons.store, "Signup as Shop", () {
                Navigator.pop(ctx);
                bottomsheetShop(context, "Signup as Shop", "Signup",
                    "Already have an account? Login.");
              }),
            ],
          );
        });
  }

  void _showSignupPopuplogin(BuildContext context, double sheight, double swidth) {
    showDialog(
        context: context,
        builder: (ctx) {
          return _accountDialog(
            sheight,
            swidth,
            "Select an Account Type",
            [
              _choice(Icons.person, "Login as User", () {
                Navigator.pop(ctx);
                bottomsheetUser(context, "Login as User", "Login",
                    "Don't have an account? Signup.", "UserLogin");
              }),
              _choice(Icons.store, "Login as Shop", () {
                Navigator.pop(ctx);
                // "Login as Shop" uses bottomsheetUser with type "ShopLogin"
                bottomsheetUser(context, "Login as Shop", "Login",
                    "Don't have an account? Signup.", "ShopLogin");
              }),
            ],
          );
        });
  }

  Widget _accountDialog(double h, double w, String title, List<Widget> items) {
    return Align(
      alignment: Alignment.center,
      child: Material(
        color: Colors.transparent,
        child: Container(
          height: h * 0.3,
          width: w * 0.8,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(27),
              color: const Color.fromARGB(255, 220, 215, 201)),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                ...items
              ]),
        ),
      ),
    );
  }

  Widget _choice(IconData icon, String title, VoidCallback fun) {
    return GestureDetector(
      onTap: fun,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        height: 55,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(color: Colors.black12, blurRadius: 8)
            ]),
        child: Row(
          children: [
            Icon(icon, color: Colors.deepPurple, size: 30),
            const SizedBox(width: 12),
            Text(title,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.deepPurple)),
          ],
        ),
      ),
    );
  }

  //────────────────────────────────────────────── USER BOTTOMSHEET ──────────────────────────────────────────────

  void bottomsheetUser(BuildContext context, String title, String btnText,
      String altText, String type) {
    bool visible = false;

    showModalBottomSheet(
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(40))),
        context: context,
        builder: (ctx) {
          return StatefulBuilder(builder: (context, setSheetState) {
            return Container(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              decoration: const BoxDecoration(
                  color: Color.fromARGB(255, 220, 215, 201),
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(40))),
              child: Form(
                key: _userFormKey,
                child: Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width * 0.06),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 20),
                      Text(title,
                          style: const TextStyle(
                              color: Color.fromARGB(255, 71, 63, 230),
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                      
                      // Show Name field only if NOT login
                      if (type == "Usersignup") 
                        _tf(name, Icons.person, "Name"),
                        
                      _tf(gmail, Icons.email_outlined, "Email"),

                      _tf(password, Icons.lock_outline, "Password",
                          pass: true,
                          visible: visible,
                          toggle: () =>
                              setSheetState(() => visible = !visible)),

                      const SizedBox(height: 15),
                      GestureDetector(
                        onTap: () async {
                          if (!_userFormKey.currentState!.validate()) return;
                          showGlobalLoader(context);

                          if (type == "Usersignup") {
                            await signupUser(
                                name, gmail, password, context, hideGlobalLoader);
                          } else if (type == "UserLogin") {
                            await loginUser(
                                name, gmail, password, context, hideGlobalLoader); // Note: name controller is unused in login logic below now
                          } else {
                            await loginShop(
                                gmail, password, context, hideGlobalLoader);
                          }
                        },
                        child: _purpleButton(btnText,
                            MediaQuery.of(context).size.width),
                      ),
                      const SizedBox(height: 10),
                      
                      // ⭐ SWITCH BETWEEN LOGIN / SIGNUP LOGIC
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context); // Close current sheet
                          if (type == "Usersignup") {
                            // Go to User Login
                            bottomsheetUser(context, "Login as User", "Login",
                                "Don't have an account? Signup.", "UserLogin");
                          } else if (type == "UserLogin") {
                            // Go to User Signup
                            bottomsheetUser(context, "Signup as User", "Signup",
                                "Already have an account? Login.", "Usersignup");
                          } else if (type == "ShopLogin") {
                            // Go to Shop Signup
                            bottomsheetShop(context, "Signup as Shop", "Signup",
                                "Already have an account? Login.");
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(altText, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          });
        });
  }

  //────────────────────────────────────────────── SHOP BOTTOMSHEET (SIGNUP ONLY) ──────────────────────────────────────────────

  void bottomsheetShop(BuildContext context, String title, String btnText,
      String altText) {
    bool visible = false;

    showModalBottomSheet(
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(40))),
        context: context,
        builder: (ctx) {
          return StatefulBuilder(builder: (context, setSheetState) {
            return Container(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              decoration: const BoxDecoration(
                  color: Color.fromARGB(255, 220, 215, 201),
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(40))),
              child: Form(
                key: _shopFormKey,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              color: Color.fromARGB(255, 71, 63, 230),
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                      _tf(storename, Icons.store, "Shop Name"),
                      _tf(location, Icons.location_on, "Location"),
                      _tf(gmail, Icons.email_outlined, "Email"),

                      _tf(password, Icons.lock_outline, "Password",
                          pass: true,
                          visible: visible,
                          toggle: () =>
                              setSheetState(() => visible = !visible)),

                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: () async {
                          if (!_shopFormKey.currentState!.validate()) return;
                          showGlobalLoader(context);
                          await registerShop(storename, location, gmail,
                              password, context, hideGlobalLoader);
                        },
                        child: _purpleButton(btnText,
                            MediaQuery.of(context).size.width),
                      ),
                      const SizedBox(height: 10),
                      
                      // ⭐ SWITCH TO SHOP LOGIN
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context); // Close signup sheet
                          // Open Login sheet (reusing bottomsheetUser logic for ShopLogin type)
                          bottomsheetUser(context, "Login as Shop", "Login",
                              "Don't have an account? Signup.", "ShopLogin");
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(altText, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          });
        });
  }

  //────────────────────────────────────────────── INPUT FIELD ──────────────────────────────

  Widget _tf(TextEditingController c, IconData i, String h,
      {bool pass = false, bool visible = false, VoidCallback? toggle}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: c,
        obscureText: pass ? !visible : false,
        validator: (v) => v == null || v.isEmpty ? "Please enter $h" : null,
        decoration: InputDecoration(
          prefixIcon: Icon(i),
          hintText: h,
          filled: true,
          fillColor: Colors.white,

          suffixIcon: pass
              ? IconButton(
                  icon: Icon(
                    visible ? Icons.visibility : Icons.visibility_off,
                    color: Colors.deepPurple,
                  ),
                  onPressed: toggle,
                )
              : null,

          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _purpleButton(String txt, double width) {
    return Container(
      height: 55,
      width: width * 0.55,
      decoration: BoxDecoration(
        color: Colors.deepPurple,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Center(
        child: Text(
          txt,
          style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }

  @override
  void dispose() {
    name.dispose();
    gmail.dispose();
    password.dispose();
    storename.dispose();
    location.dispose();
    super.dispose();
  }
}

//────────────────────────────────────────────── FIREBASE METHODS ──────────────────────────────────────────────

Future<void> signupUser(
    TextEditingController name,
    TextEditingController email,
    TextEditingController password,
    BuildContext context,
    Function hideLoader) async {
  try {
    UserCredential cred =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.text.trim(),
      password: password.text.trim(),
    );

    await FirebaseFirestore.instance
        .collection("users")
        .doc(cred.user!.uid)
        .set({
      "userId": cred.user!.uid,
      "name": name.text.trim(),
      "email": email.text.trim(),
      "createdAt": Timestamp.now(),
    });

    hideLoader();

    // Clear fields
    name.clear();
    email.clear();
    password.clear();

    Navigator.pop(context);
    showAwesomeFlushbarsucess(context, "Success", "Signup Successful");

    Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => userpage(userId: cred.user!.uid)));
  } catch (e) {
    hideLoader();
    showAwesomeFlushbar(context, "Error", e.toString());
  }
}

Future<void> loginUser(
    TextEditingController name,
    TextEditingController email,
    TextEditingController password,
    BuildContext context,
    Function hideLoader) async {
  try {
    UserCredential cred =
        await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.text.trim(),
      password: password.text.trim(),
    );

    // Removed Name check on Login to standard flow (Login usually only needs Email/Pass)
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(cred.user!.uid)
        .get();

    if (!userDoc.exists) {
      hideLoader();
      showAwesomeFlushbar(context, "Login Failed", "User not found");
      return;
    }

    hideLoader();

    // Clear fields
    name.clear();
    email.clear();
    password.clear();

    Navigator.pop(context);

    showAwesomeFlushbarsucess(context, "Welcome", "Login Successful");

    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => userpage(
                  userId: cred.user!.uid,
                )));
  } catch (e) {
    hideLoader();
    showAwesomeFlushbar(context, "Error", e.toString());
  }
}

Future<void> loginShop(
    TextEditingController email,
    TextEditingController password,
    BuildContext context,
    Function hideLoader) async {
  try {
    final query = await FirebaseFirestore.instance
        .collection("shops")
        .where("shopInfo.email", isEqualTo: email.text.trim())
        .get();

    if (query.docs.isEmpty) {
      hideLoader();
      showAwesomeFlushbar(context, "Failed", "Shop not found");
      return;
    }

    final shop = query.docs.first.data();

    if (shop["shopInfo"]["password"] != password.text.trim()) {
      hideLoader();
      showAwesomeFlushbar(context, "Failed", "Incorrect Password");
      return;
    }

    hideLoader();

    // Clear fields
    email.clear();
    password.clear();

    Navigator.pop(context);

    showAwesomeFlushbarsucess(
        context, "Success", "Welcome ${shop["shopInfo"]["name"]}");

    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => shoppage(shopID: query.docs.first.id)));
  } catch (e) {
    hideLoader();
    showAwesomeFlushbar(context, "Error", e.toString());
  }
}

Future<void> registerShop(
    TextEditingController shopName,
    TextEditingController loc,
    TextEditingController email,
    TextEditingController pass,
    BuildContext context,
    Function hideLoader) async {
  try {
    String id = FirebaseFirestore.instance.collection("shops").doc().id;

    await FirebaseFirestore.instance.collection("shops").doc(id).set({
      "shopId": id,
      "shopInfo": {
        "name": shopName.text.trim(),
        "location": loc.text.trim(),
        "email": email.text.trim(),
        "password": pass.text.trim(),
        "createdAt": Timestamp.now()
      }
    });

    hideLoader();

    // Clear fields
    shopName.clear();
    loc.clear();
    email.clear();
    pass.clear();

    Navigator.pop(context);

    showAwesomeFlushbarsucess(
        context, "Success", "Shop registered successfully");
  } catch (e) {
    hideLoader();
    showAwesomeFlushbar(context, "Error", e.toString());
  }
}