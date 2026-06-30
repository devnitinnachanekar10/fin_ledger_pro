import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  // Controllers for input fields
  final _nameController = TextEditingController();
  final _businessController = TextEditingController();
  final _gstController = TextEditingController(); 
  final _addressController = TextEditingController(); 
  final _phoneController = TextEditingController(); 
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;

  // Function to Register User
  Future<void> _signUp() async {
    if (_emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _businessController.text.isEmpty ||
        _phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Email, Password, Shop Name and Phone are required!"))
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Create User in Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // 2. Save Detailed Info in Firestore
      await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
        'ownerName': _nameController.text.trim(),
        'shopName': _businessController.text.trim(),
        'gstNumber': _gstController.text.trim().toUpperCase(),
        'address': _addressController.text.trim(),
        'shopPhone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'role': 'Admin',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Professional Profile Created!"))
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Signup Failed"))
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A237E), Color(0xFF3F51B5)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 60),
              // --- App Logo/Icon Bubble --- 
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.2), width: 2),
                ),
                child: const Icon(Icons.store_rounded, size: 50, color: Colors.white),
              ),
              const SizedBox(height: 20),
              const Text("Business Registration",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.2)),
              const Text("Register your shop for professional billing",
                  style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
              
              const SizedBox(height: 30),

              // --- Glossy Registration Form Bubble ---
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.95), // Slight transparency for glossy look
                  borderRadius: BorderRadius.circular(40),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 10))
                  ],
                ),
                child: Column(
                  children: [
                    _buildGlossyTextField(_nameController, "Owner Full Name", Icons.person_outline_rounded),
                    const SizedBox(height: 15),
                    _buildGlossyTextField(_businessController, "Shop/Business Name", Icons.store_mall_directory_outlined),
                    const SizedBox(height: 15),
                    _buildGlossyTextField(_phoneController, "Business Contact No.", Icons.phone_android_rounded, keyboardType: TextInputType.phone),
                    const SizedBox(height: 15),
                    _buildGlossyTextField(_gstController, "GST Number (Optional)", Icons.assignment_ind_outlined),
                    const SizedBox(height: 15),
                    _buildGlossyTextField(_addressController, "Shop Address", Icons.location_on_outlined, maxLines: 2),
                    const SizedBox(height: 15),
                    _buildGlossyTextField(_emailController, "Login Email", Icons.email_outlined),
                    const SizedBox(height: 15),
                    _buildGlossyTextField(_passwordController, "Password", Icons.lock_outline_rounded, isPassword: true),

                    const SizedBox(height: 35),

                    // --- Neon Glow Signup Button ---
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(color: const Color(0xFF1A237E).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _signUp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A237E),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text("CREATE ACCOUNT",
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Already have an account? Login", 
                        style: TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // --- Reusable Glossy TextField ---
  Widget _buildGlossyTextField(
      TextEditingController controller,
      String label,
      IconData icon,
      {bool isPassword = false, TextInputType keyboardType = TextInputType.text, int maxLines = 1}
      ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.5)),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.bold),
          prefixIcon: Icon(icon, color: const Color(0xFF1A237E), size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
        ),
      ),
    );
  }
}