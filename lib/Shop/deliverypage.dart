import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ShopDeliveryConfigPage extends StatefulWidget {
  // ✅ 1. Define a callback function to handle the back action
  final VoidCallback onBackPress;
  final String shopId;

  const ShopDeliveryConfigPage(
      {super.key, required this.onBackPress, required this.shopId});

  @override
  State<ShopDeliveryConfigPage> createState() => _ShopDeliveryConfigPageState();
}

class _ShopDeliveryConfigPageState extends State<ShopDeliveryConfigPage> {
  // 🔧 Configuration Constants
  // REMOVED LOCAL _shopId. Using widget.shopId directly is the correct way.
  final String _subCollection = "delivery";
  final String _docId = "config";

  // 🎨 Style Constants
  final Color _primaryColor = const Color(0xFF512DA8); // Deep Purple
  final Color _accentColor =
      const Color(0xFFF3E5F5); // Purple 50 (Matches Lottie)
  final Color _textColor = const Color(0xFF333333);
  final Color _subTextColor = const Color(0xFF757575);

  // 📦 State Variables
  bool _isLoading = true;
  bool _isSaving = false;

  // Toggle States
  bool _isStorePickupEnabled = true;
  bool _isHomeDeliveryEnabled = false;

  // Text Controllers
  final TextEditingController _maxDistanceController = TextEditingController();
  final TextEditingController _chargePerKmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchDeliverySettings();
  }

  @override
  void dispose() {
    _maxDistanceController.dispose();
    _chargePerKmController.dispose();
    super.dispose();
  }

  // 🔥 FIREBASE: Fetch Data
  Future<void> _fetchDeliverySettings() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId) // ✅ Fixed: Use widget.shopId
          .collection(_subCollection)
          .doc(_docId)
          .get();

      if (doc.exists && doc.data() != null) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        setState(() {
          _isStorePickupEnabled = data['isStorePickupEnabled'] ?? true;
          _isHomeDeliveryEnabled = data['isHomeDeliveryEnabled'] ?? false;
          _maxDistanceController.text =
              (data['maxDeliveryDistance'] ?? 5.0).toString();
          _chargePerKmController.text =
              (data['chargePerKm'] ?? 10.0).toString();
        });
      }
    } catch (e) {
      debugPrint("Error fetching settings: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Error loading settings: $e"),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🔥 FIREBASE: Save Data
  Future<void> _saveDeliverySettings() async {
    // Dismiss keyboard before saving
    FocusScope.of(context).unfocus();

    if (_isHomeDeliveryEnabled) {
      if (_maxDistanceController.text.isEmpty ||
          _chargePerKmController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Please fill in distance and price details.")),
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      double maxDist = double.tryParse(_maxDistanceController.text) ?? 0.0;
      double costKm = double.tryParse(_chargePerKmController.text) ?? 0.0;

      await FirebaseFirestore.instance
          .collection('shops')
          .doc(widget.shopId) // ✅ Fixed: Use widget.shopId
          .collection(_subCollection)
          .doc(_docId)
          .set({
        'isStorePickupEnabled': _isStorePickupEnabled,
        'isHomeDeliveryEnabled': _isHomeDeliveryEnabled,
        'maxDeliveryDistance': maxDist,
        'chargePerKm': costKm,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Delivery settings updated successfully!"),
            backgroundColor: _primaryColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Failed to save: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 📏 RESPONSIVE HELPERS
    final Size screenSize = MediaQuery.of(context).size;
    final double screenHeight = screenSize.height;
    final double screenWidth = screenSize.width;
    final bool isSmallScreen = screenHeight < 600;

    // ✅ Wrap in GestureDetector to dismiss keyboard on tap outside
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: _textColor),
            // ✅ 2. Trigger the callback provided by the parent widget
            onPressed: widget.onBackPress,
          ),
          title: Text(
            "Delivery Configuration",
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.w600,
              fontSize: isSmallScreen ? 16 : 18,
            ),
          ),
          centerTitle: true,
        ),
        body: _isLoading
            ? Center(child: CircularProgressIndicator(color: _primaryColor))
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.06), // 6% padding
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 🛵 TOP SECTION (Responsive Height)
                            _buildAnimationSection(
                                height: screenHeight * 0.25), // 25% of height

                            SizedBox(height: screenHeight * 0.03),

                            Text(
                              "Available Modes",
                              style: TextStyle(
                                color: _textColor,
                                fontWeight: FontWeight.bold,
                                fontSize: isSmallScreen ? 16 : 18,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Enable the methods your shop supports.",
                              style: TextStyle(
                                  color: _subTextColor,
                                  fontSize: isSmallScreen ? 12 : 14),
                            ),
                            SizedBox(height: screenHeight * 0.02),

                            // 🏪 STORE PICKUP TOGGLE
                            _buildSwitchCard(
                              title: "Store Pickup",
                              subtitle:
                                  "Customers collect items from your shop",
                              icon: Icons.storefront,
                              value: _isStorePickupEnabled,
                              onChanged: (val) => setState(
                                  () => _isStorePickupEnabled = val),
                            ),

                            const SizedBox(height: 16),

                            // 🚚 HOME DELIVERY TOGGLE
                            _buildSwitchCard(
                              title: "Home Delivery",
                              subtitle:
                                  "You deliver to the customer's location",
                              icon: Icons.delivery_dining,
                              value: _isHomeDeliveryEnabled,
                              onChanged: (val) => setState(
                                  () => _isHomeDeliveryEnabled = val),
                            ),

                            // ⚙️ EDITABLE CONFIG
                            AnimatedCrossFade(
                              firstChild: _buildDeliveryConfigForm(isSmallScreen),
                              secondChild: const SizedBox.shrink(),
                              crossFadeState: _isHomeDeliveryEnabled
                                  ? CrossFadeState.showFirst
                                  : CrossFadeState.showSecond,
                              duration: const Duration(milliseconds: 300),
                            ),

                            SizedBox(height: screenHeight * 0.05),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ✅ SAVE BUTTON
                  _buildSaveButton(),
                ],
              ),
      ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildAnimationSection({required double height}) {
    return Container(
      height: height,
      width: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 241, 238, 238),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Lottie.asset(
        'assets/animation.json',
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Center(
              child: Icon(Icons.moped,
                  size: 60, color: _primaryColor.withOpacity(0.5)));
        },
      ),
    );
  }

  Widget _buildSwitchCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: value ? _primaryColor : Colors.grey.shade200,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: value
                ? _primaryColor.withOpacity(0.1)
                : Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: SwitchListTile(
        activeColor: _primaryColor,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        secondary: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: value ? _accentColor : Colors.grey.shade100,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: value ? _primaryColor : _subTextColor),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: value ? _textColor : _subTextColor,
          ),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildDeliveryConfigForm(bool isSmall) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          "Delivery Settings",
          style: TextStyle(
            color: _textColor,
            fontWeight: FontWeight.bold,
            fontSize: isSmall ? 16 : 18,
          ),
        ),
        const SizedBox(height: 16),
        _buildConfigInput(
          controller: _maxDistanceController,
          label: "Maximum Delivery Distance",
          suffix: "km",
          icon: Icons.map,
        ),
        const SizedBox(height: 16),
        _buildConfigInput(
          controller: _chargePerKmController,
          label: "Delivery Charge per KM",
          suffix: "₹",
          icon: Icons.attach_money,
        ),
      ],
    );
  }

  Widget _buildConfigInput({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        controller: controller,
        // ✅ 3. Configure keyboard and action
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.done,
        style: TextStyle(color: _textColor, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          labelStyle: TextStyle(color: _subTextColor),
          icon: Icon(icon, color: _primaryColor),
          suffixText: suffix,
          suffixStyle:
              TextStyle(color: _primaryColor, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 34),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -5),
            blurRadius: 20,
          )
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _isSaving ? null : _saveDeliverySettings,
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryColor,
            elevation: 4,
            shadowColor: _primaryColor.withOpacity(0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          child: _isSaving
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              : const Text(
                  "Save Configuration",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }
}