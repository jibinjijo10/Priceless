import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:another_flushbar/flushbar.dart'; 
import 'package:smartpricetracker/Shop/Sliverappbarshop.dart';
import 'package:smartpricetracker/Shop/shoppage.dart';

// ⭐ IMPORTS for Automatic Location
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

Widget profilepage(
  double height,
  double width,
  TextEditingController storename,
  TextEditingController location,
  // ⭐ Added Controller for Precise Location
  TextEditingController preciseLocation, 
  TextEditingController ownername,
  TextEditingController gmail,
  TextEditingController password,
  String shopid,
) {
  return FutureBuilder<DocumentSnapshot>(
    future: FirebaseFirestore.instance.collection('shops').doc(shopid).get(),
    builder: (context, snapshot) {
      // 1. Handle Loading State
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }

      // 2. Handle Error State
      if (snapshot.hasError) {
        return const Center(child: Text("Error loading profile"));
      }

      // 3. Handle Data Processing
      if (snapshot.hasData && snapshot.data!.exists) {
        // Extract the main data map
        Map<String, dynamic> data =
            snapshot.data!.data() as Map<String, dynamic>;

        // Extract the shopInfo map (handling if it's null)
        Map<String, dynamic> shopInfo = data['shopInfo'] ?? {};

        // --- Schedule updates for AFTER the build finishes ---
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          // Store Name
          String newName = shopInfo['name'] ?? "Add Data";
          if (storename.text != newName) storename.text = newName;

          // Location (General)
          String newLocation = shopInfo['location'] ?? "Add Data";
          if (location.text != newLocation) location.text = newLocation;

          // Email
          String newEmail = shopInfo['email'] ?? "Add Data";
          if (gmail.text != newEmail) gmail.text = newEmail;

          // Password
          String newPassword = shopInfo['password'] ?? "Add Data";
          if (password.text != newPassword) password.text = newPassword;

          // Owner Name
          String newOwner = shopInfo['ownerName'] ?? "Add Data";
          if (ownername.text != newOwner) ownername.text = newOwner;

          // ⭐ FETCH PRECISE LOCATION FROM SUBCOLLECTION
          // Since we moved it to a subcollection, we need to fetch it separately here
          try {
            var locationDoc = await FirebaseFirestore.instance
                .collection('shops')
                .doc(shopid)
                .collection('locationdetails')
                .doc('current') // accessing the 'current' document
                .get();

            if (locationDoc.exists) {
              String locData = locationDoc.data()?['preciseLocation'] ?? "Tap to set GPS";
              if (preciseLocation.text != locData) {
                preciseLocation.text = locData;
              }
            } else {
               // Optional: If no subcollection data exists yet
               if (preciseLocation.text.isEmpty) preciseLocation.text = "Tap to set GPS";
            }
          } catch (e) {
            print("Error fetching location details: $e");
          }
        });

        // Variables for the Header Display
        String displayStoreName = shopInfo['name'] ?? "No Name";
        String displayEmail = shopInfo['email'] ?? "No Email";

        return CustomScrollView(
          slivers: [
            silverappbarfn("Profile", height),
            SliverToBoxAdapter(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    // Profile Header
                    return Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Container(
                        height: height * 0.12,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(height * 0.02),
                          color: const Color.fromARGB(255, 194, 178, 225),
                        ),
                        child: Stack(
                          children: [
                            Padding(
                              padding: EdgeInsets.only(
                                  top: height * 0.01,
                                  left: width * 0.06,
                                  bottom: height * 0.01),
                              child: Container(
                                height: height * 0.1,
                                width: height * 0.12,
                                color: Colors.transparent,
                                child: Center(
                                  child: Container(
                                    height: height * 0.08,
                                    width: height * 0.085,
                                    decoration: BoxDecoration(
                                      color: Colors.amber,
                                      borderRadius:
                                          BorderRadius.circular(height * 0.04),
                                      border: Border.all(
                                        color: Colors.black,
                                        width: width * 0.005,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // ---- GLOWING TEXT INSIDE ----
                            Padding(
                              padding: EdgeInsets.only(
                                  top: height * 0.022, left: width * 0.34),
                              child: AnimatedGlowingText(
                                text: displayStoreName,
                                style: const TextStyle(
                                  fontSize: 19, 
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white, 
                                ),
                              ),
                            ),
                            // ---- SCROLLABLE GMAIL ----
                            Padding(
                              padding: EdgeInsets.only(
                                  top: height * 0.055, left: width * 0.34),
                              child: SizedBox(
                                width: width * 0.6, 
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  child: Text(
                                    displayEmail,
                                    style: const TextStyle(
                                      fontSize: 17,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  } else if (index == 1) {
                    return Padding(
                      padding: EdgeInsets.only(left: width * 0.025),
                      child: const Text(
                        "Business Information",
                        style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                    );
                  } else if (index == 2) {
                    // STORE NAME
                    return profilecontainers(
                        height,
                        width,
                        "Store Name",
                        const Icon(Icons.storefront),
                        context,
                        storename,
                        shopid,
                        'shopInfo.name');
                  } else if (index == 3) {
                    // LOCATION (General)
                    return profilecontainers(
                        height,
                        width,
                        "City/Town",
                        const Icon(Icons.location_city),
                        context,
                        location,
                        shopid,
                        'shopInfo.location');
                  } else if (index == 4) {
                    // ⭐ PRECISE LOCATION (GPS)
                    return profilecontainersPrecise(
                        height,
                        width,
                        "Precise Location",
                        const Icon(Icons.my_location, color: Colors.redAccent),
                        context,
                        preciseLocation,
                        shopid
                    );
                  } else if (index == 5) {
                    return Padding(
                      padding: EdgeInsets.only(left: width * 0.025),
                      child: const Text(
                        "Owner Information",
                        style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                    );
                  } else if (index == 6) {
                    // OWNER NAME
                    return profilecontainers(
                        height,
                        width,
                        "Owner Name",
                        const Icon(Icons.person),
                        context,
                        ownername,
                        shopid,
                        'shopInfo.ownerName');
                  } else if (index == 7) {
                    return Padding(
                      padding: EdgeInsets.only(left: width * 0.025),
                      child: const Text(
                        "Account Information",
                        style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                    );
                  } else if (index == 8) {
                    // GMAIL
                    return profilecontainers(
                        height,
                        width,
                        "Gmail",
                        const Icon(Icons.email_outlined),
                        context,
                        gmail,
                        shopid,
                        'shopInfo.email');
                  } else if (index == 9) {
                    // PASSWORD
                    return profilecontainers(
                        height,
                        width,
                        "Password",
                        const Icon(Icons.lock_outline),
                        context,
                        password,
                        shopid,
                        'shopInfo.password');
                  } else if (index == 10) {
                    return profilecontainersshopid(height, width, "Shop ID",
                        const Icon(Icons.tag), context, shopid);
                  }
                  return const Text("No profile Containers added");
                },
                separatorBuilder: (context, index) {
                  return const SizedBox(height: 12);
                },
                itemCount: 11, // Increased item count
              ),
            )
          ],
        );
      } else {
        return const Center(child: Text("Shop data not found"));
      }
    },
  );
}

//---- General Input Container -----
Widget profilecontainers(
  double height,
  double width,
  String textdata,
  Icon icon,
  context,
  TextEditingController controller,
  String shopid,
  String fieldKey,
) {
  return Container(
    height: height * 0.07,
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color.fromARGB(255, 194, 178, 225),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.deepPurple.withOpacity(0.2), 
          offset: const Offset(2, 3), 
          blurRadius: 5, 
          spreadRadius: 0,
        ),
      ],
    ),
    child: Row(
      children: [
        icon,
        Padding(
            padding: const EdgeInsets.only(left: 10), child: Text(textdata)),
        const Spacer(),
        GestureDetector(
          onTap: () {
            if (controller.text == "Add Data") {
              controller.clear();
            }

            showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: Center(child: Text("Enter $textdata")),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        textfieldbuilder(
                            height, width, textdata, icon, 1, controller),
                        SizedBox(
                          height: height * 0.02,
                        ),
                        Center(
                          child: GestureDetector(
                            onTap: () async {
                              if (controller.text.trim().isEmpty) {
                                showAwesomeFlushbarFailure(context, "Required",
                                    "$textdata cannot be empty");
                                return;
                              }

                              try {
                                await FirebaseFirestore.instance
                                    .collection('shops')
                                    .doc(shopid)
                                    .update({
                                  fieldKey: controller.text.trim(),
                                });

                                Navigator.pop(context);
                                showAwesomeFlushbarsucess(context, "Great!",
                                    "Updated Successfully!");
                              } catch (e) {
                                showAwesomeFlushbarFailure(
                                    context, "Error", "Something went wrong.");
                              }
                            },
                            child: Container(
                              child: const Center(
                                  child: Text("Submit",
                                      style: TextStyle(color: Colors.white))),
                              height: height * 0.04,
                              width: width * 0.2,
                              decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(height * 0.02),
                                  boxShadow: const [
                                    BoxShadow(
                                        color:
                                            Color.fromARGB(255, 129, 109, 161),
                                        blurRadius: 2,
                                        spreadRadius: 2)
                                  ],
                                  color: Colors.deepPurple),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                });
          },
          child: const Icon(Icons.arrow_forward),
        )
      ],
    ),
  );
}

// ⭐ NEW SPECIAL WIDGET FOR PRECISE LOCATION
Widget profilecontainersPrecise(
  double height,
  double width,
  String textdata,
  Icon icon,
  context,
  TextEditingController controller,
  String shopid,
) {
  return Container(
    height: height * 0.07,
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color.fromARGB(255, 194, 178, 225),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.deepPurple.withOpacity(0.2), 
          offset: const Offset(2, 3), 
          blurRadius: 5, 
          spreadRadius: 0,
        ),
      ],
    ),
    child: Row(
      children: [
        icon,
        Padding(
            padding: const EdgeInsets.only(left: 10), child: Text(textdata)),
        const Spacer(),
        GestureDetector(
          onTap: () {
            // Logic to get Location
            showDialog(
              context: context,
              builder: (ctx) {
                bool isGettingLocation = false;
               
                return StatefulBuilder(
                  builder: (context, setState) {
                    return AlertDialog(
                      title: const Center(child: Text("Update Location")),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            "This will save your precise coordinates and address so users can find you on the map.",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 20),
                          if (isGettingLocation)
                            const CircularProgressIndicator()
                          else
                            // Show current value if not fetching
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8)
                              ),
                              child: Text(
                                controller.text.isEmpty || controller.text == "Add Data" 
                                  ? "No precise location set"
                                  : controller.text,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          
                          const SizedBox(height: 20),

                          // GET GPS BUTTON
                          GestureDetector(
                            onTap: () async {
                              setState(() => isGettingLocation = true);

                              try {
                                // 1. Check Permissions
                                LocationPermission permission = await Geolocator.checkPermission();
                                if (permission == LocationPermission.denied) {
                                  permission = await Geolocator.requestPermission();
                                  if (permission == LocationPermission.denied) {
                                    setState(() => isGettingLocation = false);
                                    Navigator.pop(context);
                                    showAwesomeFlushbarFailure(context, "Denied", "Location permission denied");
                                    return;
                                  }
                                }

                                // 2. Get Position (High Accuracy)
                                Position position = await Geolocator.getCurrentPosition(
                                  desiredAccuracy: LocationAccuracy.high
                                );

                                // 3. Get Address from Lat/Long
                                List<Placemark> placemarks = await placemarkFromCoordinates(
                                  position.latitude, 
                                  position.longitude
                                );

                                String formattedAddress = "";
                                if (placemarks.isNotEmpty) {
                                   Placemark place = placemarks[0];
                                   String street = place.street ?? "";
                                   String subLocality = place.subLocality ?? "";
                                   String locality = place.locality ?? "";

                                   if(street.isNotEmpty) formattedAddress += "$street, ";
                                   if(subLocality.isNotEmpty) formattedAddress += "$subLocality, ";
                                   if(locality.isNotEmpty) formattedAddress += locality;
                                }

                                // 4. Create Final String with Lat/Long
                                String lat = position.latitude.toStringAsFixed(4);
                                String long = position.longitude.toStringAsFixed(4);
                                String finalString = "$formattedAddress ($lat, $long)";

                                // ⭐ 5. Save to SUBCOLLECTION 'locationdetails'
                                await FirebaseFirestore.instance
                                    .collection('shops')
                                    .doc(shopid)
                                    .collection('locationdetails') // Subcollection Name
                                    .doc('current') // Doc ID (Fixed as 'current')
                                    .set({
                                      'preciseLocation': finalString,
                                      'latitude': position.latitude,
                                      'longitude': position.longitude,
                                      'timestamp': FieldValue.serverTimestamp(),
                                    });
                                
                                // ⭐ 6. Remove from PARENT 'shopInfo' (Cleanup)
                                await FirebaseFirestore.instance
                                    .collection('shops')
                                    .doc(shopid)
                                    .update({
                                      'shopInfo.preciseLocation': FieldValue.delete(),
                                      'shopInfo.latitude': FieldValue.delete(),
                                      'shopInfo.longitude': FieldValue.delete(),
                                    });
                               
                                // 7. Update Local Controller
                                controller.text = finalString;

                                Navigator.pop(context);
                                showAwesomeFlushbarsucess(context, "Location Saved", "Precise location updated to Subcollection!");

                              } catch (e) {
                                print(e);
                                setState(() => isGettingLocation = false);
                                showAwesomeFlushbarFailure(context, "Error", "Could not fetch location: $e");
                              }
                            },
                            child: Container(
                              height: height * 0.05,
                              width: width * 0.7,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(height * 0.02),
                                color: Colors.blueAccent,
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                    offset: Offset(0,2)
                                  )
                                ]
                              ),
                              child:  Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.gps_fixed, color: Colors.white, size: height * 0.02),
                                  SizedBox(width: 8),
                                  Text("Get Current GPS Location", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                );
              }
            );
          },
          child: const Icon(Icons.arrow_forward),
        )
      ],
    ),
  );
}

//----Shop id Containers (Read Only)----
Widget profilecontainersshopid(double height, double width, String textdata,
    Icon icon, context, String shopid) {
  return Container(
    height: height * 0.07,
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color.fromARGB(255, 194, 178, 225),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.deepPurple.withOpacity(0.2),
          offset: const Offset(2, 3),
          blurRadius: 5,
          spreadRadius: 0,
        ),
      ],
    ),
    child: Row(
      children: [
        icon,
        Padding(
            padding: const EdgeInsets.only(left: 10), child: Text(textdata)),
        const Spacer(),
        GestureDetector(
          onTap: () {
            showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: const Center(child: Text("Here is your Shop ID")),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SelectableText(shopid),
                        SizedBox(
                          height: height * 0.02,
                        ),
                        Center(
                          child: GestureDetector(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: shopid));
                              showAwesomeFlushbarsucess(
                                  context, "Copied", "Shop ID copied!");
                            },
                            child: Container(
                              child: const Center(
                                  child: Text("Copy",
                                      style: TextStyle(color: Colors.white))),
                              height: height * 0.04,
                              width: width * 0.2,
                              decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(height * 0.02),
                                  boxShadow: const [
                                    BoxShadow(
                                        color:
                                            Color.fromARGB(255, 129, 109, 161),
                                        blurRadius: 2,
                                        spreadRadius: 2)
                                  ],
                                  color: Colors.deepPurple),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                });
          },
          child: const Icon(Icons.arrow_forward),
        )
      ],
    ),
  );
}

//---- Textfield Builder ----
Widget textfieldbuilder(double height, double width, String productname,
    Icon icon, int maxlines, TextEditingController controller) {
  return TextFormField(
    controller: controller,
    maxLines: maxlines,
    decoration: InputDecoration(
        prefixIcon: icon,
        fillColor: Colors.deepPurple[100],
        filled: true,
        labelText: productname,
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
    validator: (value) {
      if (value == null || value.trim().isEmpty) {
        return "$productname cannot be empty";
      }
      return null;
    },
  );
}

// ==========================================
// GLOWING TEXT WIDGET
// ==========================================
class AnimatedGlowingText extends StatefulWidget {
  final String text;
  final TextStyle style;
  const AnimatedGlowingText({super.key, required this.text, required this.style});

  @override
  State<AnimatedGlowingText> createState() => _AnimatedGlowingTextState();
}

class _AnimatedGlowingTextState extends State<AnimatedGlowingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6), 
    )..repeat(); 
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return LayoutBuilder(builder: (context, constraints) {
          final w = constraints.maxWidth.clamp(0.0, double.infinity);
          final h = constraints.maxHeight.clamp(0.0, double.infinity);
          final double travel = w == 0 ? 0.0 : w; 
          final double offset = (_controller.value * travel);

          final gradient = LinearGradient(
            colors: const [
              Color(0xFF222222), 
              Color(0xFF5B2AD0), 
              Color(0xFFFFC107), 
              Color(0xFF5B2AD0),
              Color(0xFF222222),
            ],
            stops: const [0.0, 0.30, 0.50, 0.70, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.topRight,
            tileMode: TileMode.repeated, 
          );

          final shaderRect = Rect.fromLTWH(-w + offset, 0, w * 3, h == 0 ? 1 : h);

          return ShaderMask(
            shaderCallback: (_) => gradient.createShader(shaderRect),
            blendMode: BlendMode.srcIn,
            child: Text(widget.text, style: widget.style),
          );
        });
      },
    );
  }
}

// ==========================================
// FLUSHBAR HELPER FUNCTIONS
// ==========================================

// 1. Success Flushbar (Green)
void showAwesomeFlushbarsucess(
    BuildContext context, String title, String message) {
  Flushbar(
    title: title,
    messageText: SizedBox(
      height: 18,
      width: MediaQuery.of(context).size.width * 0.55,
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 13,
        ),
      ),
    ),
    icon: const Icon(
      Icons.verified_rounded,
      size: 26,
      color: Colors.white,
    ),
    margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    flushbarStyle: FlushbarStyle.FLOATING,
    flushbarPosition: FlushbarPosition.BOTTOM,
    borderRadius: BorderRadius.circular(18),
    backgroundGradient: const LinearGradient(
      colors: [Colors.green, Colors.green, Colors.green, Colors.green],
      stops: [0.0, 0.01, 0.12, 1.0],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    ),
    boxShadows: const [
      BoxShadow(
          color: Colors.black26, blurRadius: 8, offset: Offset(0, 2)),
    ],
    isDismissible: true,
    duration: const Duration(seconds: 2),
    animationDuration: const Duration(milliseconds: 600),
    forwardAnimationCurve: Curves.easeOutBack,
    reverseAnimationCurve: Curves.easeInCirc,
    titleColor: Colors.white,
    titleSize: 16,
    shouldIconPulse: false,
    mainButton: TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text(
        "OK",
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    ),
  ).show(context);
}

// 2. Failure Flushbar (Red)
void showAwesomeFlushbarFailure(
    BuildContext context, String title, String message) {
  Flushbar(
    title: title,
    messageText: SizedBox(
      height: 20,
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 14,
        ),
      ),
    ),
    icon: const Icon(
      Icons.error_rounded,
      size: 26,
      color: Colors.white,
    ),
    flushbarStyle: FlushbarStyle.FLOATING,
    flushbarPosition: FlushbarPosition.BOTTOM,
    borderRadius: BorderRadius.circular(18),
    margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    backgroundGradient: const LinearGradient(
      colors: [
        Color.fromARGB(255, 186, 105, 93),
        Color.fromARGB(255, 186, 105, 93),
      ],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    ),
    boxShadows: const [
      BoxShadow(color: Colors.black26, offset: Offset(0, 2), blurRadius: 8),
    ],
    isDismissible: true,
    duration: const Duration(seconds: 3),
    animationDuration: const Duration(milliseconds: 600),
    forwardAnimationCurve: Curves.easeOutBack,
    reverseAnimationCurve: Curves.easeInCirc,
    titleColor: Colors.white,
    titleSize: 16,
    shouldIconPulse: false,
    mainButton: TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text(
        "OK",
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  ).show(context);
}