import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_sign_in/google_sign_in.dart'; 
import 'profile_screen.dart';
import 'login_screen.dart'; 
import '../main.dart'; // appLanguage ValueNotifier साठी
import 'dashboard_screen.dart'; // फिक्स: तुमच्या प्रोजेक्टमधील फाईलचे अचूक नाव

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // --- Privacy Policy Dialog ---
  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: const Row(
          children: [
            Icon(Icons.security_rounded, color: Color(0xFF1A237E)),
            SizedBox(width: 10),
            Text("Privacy Policy", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("1. Data Security", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E), fontSize: 14)),
              SizedBox(height: 5),
              Text("Your business data, including customer details and transactions, is securely stored on Firebase Cloud.", style: TextStyle(fontSize: 12)),
              SizedBox(height: 15),
              Text("2. Privacy Commitment", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E), fontSize: 14)),
              SizedBox(height: 5),
              Text("FinLedgerPro does not share or sell your data to any third-party services.", style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("I Understand", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
          ),
        ],
      ),
    );
  }

  // --- Contact Developer Options ---
  void _showContactOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent, 
      builder: (context) => Container(
        padding: const EdgeInsets.all(25),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            const Text("Support & Contact", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1A237E))),
            const SizedBox(height: 25),
            _contactTile(context, "WhatsApp Support", Icons.chat_bubble_rounded, const Color(0xFF25D366), () async {
              const String phone = "9370122074"; 
              final Uri url = Uri.parse("https://wa.me/$phone?text=Hi, I need help with FinLedgerPro app.");
              await launchUrl(url, mode: LaunchMode.externalApplication);
            }),
            const SizedBox(height: 10),
            _contactTile(context, "Send an Email", Icons.email_rounded, Colors.redAccent, () async {
              final Uri emailUri = Uri(scheme: 'mailto', path: 'finledgerpro205@gmail.com');
              await launchUrl(emailUri);
            }),
            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }

  Widget _contactTile(BuildContext context, String title, IconData icon, Color col, VoidCallback tap) {
    return Container(
      decoration: BoxDecoration(color: col.withOpacity(0.08), borderRadius: BorderRadius.circular(18)),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: col, radius: 18, child: Icon(icon, color: Colors.white, size: 18)),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: col, fontSize: 14)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
        onTap: tap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        // १. बॅक बटण फिक्स: Blackout टाळण्यासाठी pushReplacement वापरले आहे
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () {
            // फिक्स: येथून 'const' काढले आहे आणि DashboardScreen() वापरले आहे
            Navigator.pushReplacement(
              context, 
              MaterialPageRoute(builder: (context) => const DashboardScreen()) 
            );
          },
        ),
        title: const Text("Settings", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A237E), 
        elevation: 0, 
        centerTitle: true,
      ),
      body: ValueListenableBuilder<String>(
        valueListenable: appLanguage,
        builder: (context, currentLang, child) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              const SizedBox(height: 25),
              
              // --- USER PROFILE HEADER CARD ---
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF1A237E), Color(0xFF3F51B5)]),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: const Color(0xFF1A237E).withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      child: const Icon(Icons.person_rounded, color: Colors.white, size: 35),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user?.email?.split('@')[0].toUpperCase() ?? "BUSINESS USER", 
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(user?.email ?? "", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 35),
              _sectionTitle("APP CUSTOMIZATION"),
              
              _settingsBubble(
                icon: Icons.translate_rounded, 
                iconCol: Colors.deepPurple,
                title: "App Language", 
                sub: "Currently: $currentLang",
                trailing: DropdownButton<String>(
                  value: currentLang,
                  underline: Container(),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.deepPurple),
                  items: ['English', 'Marathi', 'Hindi'].map((lang) => DropdownMenuItem(
                    value: lang, 
                    child: Text(lang, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold))
                  )).toList(),
                  onChanged: (val) {
                    if (val != null) appLanguage.value = val;
                  },
                ),
                onTap: () {},
              ),

              const SizedBox(height: 25),
              _sectionTitle("BUSINESS MANAGEMENT"),
              _settingsBubble(
                icon: Icons.store_mall_directory_rounded, iconCol: Colors.indigo,
                title: "Shop Profile", sub: "Update shop details",
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen())),
              ),
              
              const SizedBox(height: 25),
              _sectionTitle("SUPPORT & LEGAL"),
              _settingsBubble(
                icon: Icons.description_rounded, iconCol: Colors.orange,
                title: "Privacy Policy", sub: "Data safety & terms",
                onTap: () => _showPrivacyPolicy(context),
              ),
              const SizedBox(height: 12),
              _settingsBubble(
                icon: Icons.contact_support_rounded, iconCol: Colors.blue,
                title: "Contact Developer", sub: "Chat with us",
                onTap: () => _showContactOptions(context),
              ),

              const SizedBox(height: 40),
              InkWell(
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  await GoogleSignIn().signOut();
                  if (context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.1)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                      SizedBox(width: 10),
                      Text("Sign Out Account", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
              const Center(child: Text("FinLedgerPro v1.0.0", style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 1))),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 5, bottom: 12),
      child: Text(title, style: TextStyle(fontWeight: FontWeight.w900, color: Colors.blueGrey.shade300, fontSize: 11, letterSpacing: 1.2)),
    );
  }

  Widget _settingsBubble({required IconData icon, required Color iconCol, required String title, required String sub, required VoidCallback onTap, Widget? trailing}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(25),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(25),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: iconCol.withOpacity(0.1), borderRadius: BorderRadius.circular(15)),
              child: Icon(icon, color: iconCol, size: 22),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
                const SizedBox(height: 2),
                Text(sub, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              ]),
            ),
            trailing ?? Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}