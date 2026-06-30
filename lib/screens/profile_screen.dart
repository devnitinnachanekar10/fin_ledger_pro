import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../main.dart'; // Global bhasha notifier sathi

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _shopNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _gstController = TextEditingController();
  final _phoneController = TextEditingController();
  final _upiController = TextEditingController(); // QR Code sathi UPI ID field
  bool _isLoading = false;

  String _selectedLang = appLanguage.value;

  final Map<String, Map<String, String>> _localized = {
    'English': {
      'title': 'Edit Business Profile',
      'identity': 'Business Identity',
      'shop_name': 'Shop Name',
      'phone': 'Contact Number',
      'upi': 'UPI ID (for Payment QR)',
      'gst': 'GST Number (Optional)',
      'address': 'Shop Address',
      'save': 'SAVE CHANGES',
      'msg': 'Business Profile Updated Successfully!',
      'error': 'Shop Name and Phone Number are required!'
    },
    'Marathi': {
      'title': 'व्यवसाय प्रोफाइल संपादित करा',
      'identity': 'व्यवसाय ओळख',
      'shop_name': 'दुकानाचे नाव',
      'phone': 'संपर्क क्रमांक',
      'upi': 'UPI आयडी (पेमेंट QR साठी)',
      'gst': 'जीएसटी क्रमांक (पर्यायी)',
      'address': 'दुकानाचा पत्ता',
      'save': 'बदल जतन करा',
      'msg': 'व्यवसाय प्रोफाइल यशस्वीरित्या जतन झाले!',
      'error': 'दुकानाचे नाव आणि फोन नंबर आवश्यक आहे!'
    },
    'Hindi': {
      'title': 'व्यापार प्रोफ़ाइल संपादित करें',
      'identity': 'व्यापार पहचान',
      'shop_name': 'दुकान का नाम',
      'phone': 'संपर्क नंबर',
      'upi': 'UPI आईडी (पेमेंट QR के लिए)',
      'gst': 'जीएसटी नंबर (वैकल्पिक)',
      'address': 'दुकान का पता',
      'save': 'बदलाव सुरक्षित करें',
      'msg': 'व्यापार प्रोफ़ाइल सफलतापूर्वक अपडेट हो गई!',
      'error': 'दुकान का नाम और फोन नंबर अनिवार्य है!'
    }
  };

  @override
  void initState() {
    super.initState();
    _selectedLang = appLanguage.value;
    _loadAdminData();
  }

  Future<void> _loadAdminData() async {
    setState(() => _isLoading = true);
    try {
      var doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .get();

      if (doc.exists) {
        setState(() {
          _shopNameController.text = doc['shopName'] ?? "";
          _addressController.text = doc['address'] ?? "";
          _gstController.text = doc['gstNumber'] ?? "";
          _phoneController.text = doc['shopPhone'] ?? "";
          _upiController.text = doc['upiId'] ?? ""; 
        });
      }
    } catch (e) {
      debugPrint("Error loading data: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateProfile() async {
    var t = _localized[_selectedLang]!;
    if (_shopNameController.text.trim().isEmpty || _phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t['error']!)));
      return;
    }

    setState(() => _isLoading = true);
    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'shopName': _shopNameController.text.trim(),
        'address': _addressController.text.trim(),
        'gstNumber': _gstController.text.trim().toUpperCase(),
        'shopPhone': _phoneController.text.trim(),
        'upiId': _upiController.text.trim(), 
        'email': FirebaseAuth.instance.currentUser!.email,
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t['msg']!)));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Update failed: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    var t = _localized[_selectedLang]!;
    String currentUserId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Text(t['title']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF1A237E),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        // --- UPDATED ATTRACTIVE TOP RIGHT ICONS ---
        actions: [
          // Cloud Status Bubble
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').doc(currentUserId).snapshots(),
            builder: (context, snapshot) {
              bool isOnline = snapshot.connectionState == ConnectionState.active;
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: Icon(
                  isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                  color: isOnline ? Colors.greenAccent : Colors.orangeAccent,
                  size: 18,
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          // Language Selection Bubble
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: DropdownButton<String>(
              value: appLanguage.value,
              dropdownColor: const Color(0xFF1A237E),
              icon: const Icon(Icons.translate_rounded, color: Colors.white, size: 16),
              underline: Container(),
              items: ['English', 'Marathi', 'Hindi'].map((String lang) {
                return DropdownMenuItem<String>(
                  value: lang,
                  child: Text(lang, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedLang = val;
                    appLanguage.value = val;
                  });
                }
              },
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // --- Glossy Profile Bubble Header ---
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(bottom: 30),
                    decoration: const BoxDecoration(
                      color: Color(0xFF1A237E),
                      borderRadius: BorderRadius.only(bottomLeft: Radius.circular(50), bottomRight: Radius.circular(50)),
                    ),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.account_balance_wallet_rounded, size: 50, color: Color(0xFF1A237E)),
                        ),
                        const SizedBox(height: 15),
                        Text(t['identity']!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      children: [
                        _buildGlossyTextField(_shopNameController, t['shop_name']!, Icons.store_rounded),
                        const SizedBox(height: 15),
                        _buildGlossyTextField(_phoneController, t['phone']!, Icons.phone_android_rounded, keyboard: TextInputType.phone),
                        const SizedBox(height: 15),
                        _buildGlossyTextField(_upiController, t['upi']!, Icons.qr_code_2_rounded), 
                        const SizedBox(height: 15),
                        _buildGlossyTextField(_gstController, t['gst']!, Icons.assignment_ind_rounded),
                        const SizedBox(height: 15),
                        _buildGlossyTextField(_addressController, t['address']!, Icons.location_on_rounded, maxLines: 3),
                        const SizedBox(height: 30),

                        // --- Bubble Save Button ---
                        SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: ElevatedButton(
                            onPressed: _updateProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A237E),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                              elevation: 10,
                              shadowColor: const Color(0xFF1A237E).withOpacity(0.4),
                            ),
                            child: Text(t['save']!, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  // --- Glossy Bubble Textfield Widget ---
  Widget _buildGlossyTextField(TextEditingController controller, String label, IconData icon, {int maxLines = 1, TextInputType keyboard = TextInputType.text}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, spreadRadius: 1)],
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFF1A237E)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(18),
        ),
      ),
    );
  }
}