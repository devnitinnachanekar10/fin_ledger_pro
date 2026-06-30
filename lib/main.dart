import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/shop_details_screen.dart';

// --- Global Scope Variables ---
ValueNotifier<String> appLanguage = ValueNotifier<String>('English');

// --- Global Translations Map (Updated for Shopkeeper Clarity) ---
final Map<String, Map<String, Map<String, String>>> appTranslations = {
  'English': {
    'dash': {
      'title': 'FinLedgerPro',
      'give': 'PENDING',        // ग्राहकाकडून येणे बाकी (लाल रंगासाठी)
      'get': 'COLLECTED',      // ग्राहकाकडून मिळालेले (हिरव्या रंगासाठी)
      'search': 'Search Customer...',
      'add': 'ADD CUSTOMER',
    },
    'rep': {'title': 'Reports'},
    'prof': {'title': 'Profile'},
  },
  'Marathi': {
    'dash': {
      'title': 'फिनलेजर प्रो',
      'give': 'बाकी उधारी',      // ग्राहकाकडे बाकी असलेले पैसे
      'get': 'एकूण जमा',        // ग्राहकाकडून मिळालेले पैसे
      'search': 'ग्राहक शोधा...',
      'add': 'ग्राहक जोडा',
    },
    'rep': {'title': 'अहवाल'},
    'prof': {'title': 'प्रोफाइल'},
  },
  'Hindi': {
    'dash': {
      'title': 'फिनलेजर प्रो',
      'give': 'बाकी उधारी',
      'get': 'कुल जमा',
      'search': 'ग्राहक खोजें...',
      'add': 'ग्राहक जोड़ें',
    },
    'rep': {'title': 'रिपोर्ट्स'},
    'prof': {'title': 'प्रोफाइल'},
  }
};

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    
    // --- Memory मधून सेव्ह केलेली भाषा लोड करा ---
    final prefs = await SharedPreferences.getInstance();
    String? savedLang = prefs.getString('language');
    if (savedLang != null) {
      appLanguage.value = savedLang; 
    }
    
  } catch (e) {
    debugPrint("Initialization Error: $e");
  }
  runApp(const FinLedgerPro());
}

class FinLedgerPro extends StatelessWidget {
  const FinLedgerPro({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, currentLang, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'FinLedgerPro',
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1A237E),
              primary: const Color(0xFF1A237E),
            ),
            textTheme: GoogleFonts.poppinsTextTheme(),
          ),
          home: StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, authSnapshot) {
              if (authSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }

              if (authSnapshot.hasData) {
                final String uid = authSnapshot.data!.uid;

                return FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
                  builder: (context, userSnapshot) {
                    if (userSnapshot.connectionState == ConnectionState.waiting) {
                      return const Scaffold(body: Center(child: CircularProgressIndicator()));
                    }

                    if (!userSnapshot.hasData ||
                        !userSnapshot.data!.exists ||
                        userSnapshot.data?['shopName'] == null) {
                      return const ShopDetailsScreen();
                    }

                    return const DashboardScreen();
                  },
                );
              }

              return const LoginScreen();
            },
          ),
        );
      },
    );
  }
}