import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:shared_preferences/shared_preferences.dart'; 
import '../main.dart';
import 'transaction_screen.dart';
import 'reports_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String searchQuery = "";
  String _selectedLang = appLanguage.value;
  String activeFilter = 'all'; 

  late stt.SpeechToText _speech;
  bool _isListening = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _selectedLang = appLanguage.value;
  }

  // --- Voice Search & Add Customer (Keep as is) ---
  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) => setState(() {
            searchQuery = val.recognizedWords.toLowerCase();
            _searchController.text = val.recognizedWords;
          }),
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  void _showAddCustomerDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    var t = appTranslations[appLanguage.value]!['dash']!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        backgroundColor: Colors.white,
        title: Column(
          children: [
            Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: const Color(0xFF1A237E).withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.person_add_rounded, color: Color(0xFF1A237E), size: 30)),
            const SizedBox(height: 10),
            Text(t['add']!, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: InputDecoration(labelText: "Customer Name", border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
            const SizedBox(height: 15),
            TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: "Phone Number", border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A237E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            onPressed: () async {
              if (nameController.text.isNotEmpty && phoneController.text.isNotEmpty) {
                await FirebaseFirestore.instance.collection('customers').add({'name': nameController.text.trim(), 'phone': phoneController.text.trim(), 'balance': 0.0, 'addedBy': FirebaseAuth.instance.currentUser!.uid, 'createdAt': FieldValue.serverTimestamp()});
                Navigator.pop(context);
              }
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- १. LIVE STATS LOGIC (अचूक बेरीज) ---
  Widget _buildLiveStats(String uid, Map<String, String> t) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('customers').where('addedBy', isEqualTo: uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();

        return StreamBuilder<List<double>>(
          stream: Stream.fromFuture(Future.wait(snapshot.data!.docs.map((customer) async {
            var trans = await customer.reference.collection('transactions').where('status', isEqualTo: 'pending').get();
            double sum = 0;
            for (var doc in trans.docs) { sum += (doc['amount'] as num).toDouble(); }
            return sum;
          }))),
          builder: (context, pendingSnapshot) {
            double totalUdhari = 0; 
            double totalCollected = 0;

            if (pendingSnapshot.hasData) {
              totalUdhari = pendingSnapshot.data!.fold(0, (prev, element) => prev + element);
            }

            for (var doc in snapshot.data!.docs) {
              double bal = (doc['balance'] as num).toDouble();
              if (bal < 0) totalCollected += bal.abs();
            }

            return Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                // PENDING (लाल कार्ड) - सिंगल क्लिकवर फिल्टर, डबल क्लिकवर रीसेट
                _clickableBalanceStat(
                  "PENDING", 
                  "₹${totalUdhari.toStringAsFixed(0)}", 
                  Colors.redAccent, 
                  activeFilter == 'give', 
                  () => setState(() => activeFilter = 'give'),
                  () => setState(() => activeFilter = 'all')
                ),
                // COLLECTED (हिरवे कार्ड) - सिंगल क्लिकवर फिल्टर, डबल क्लिकवर रीसेट
                _clickableBalanceStat(
                  "COLLECTED", 
                  "₹${totalCollected.toStringAsFixed(0)}", 
                  Colors.greenAccent, 
                  activeFilter == 'get', 
                  () => setState(() => activeFilter = 'get'),
                  () => setState(() => activeFilter = 'all')
                ),
              ]),
              const SizedBox(height: 15),
              Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5), decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)), child: Text("Total Active Customers: ${snapshot.data!.docs.length}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
            ]);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String currentUserId = FirebaseAuth.instance.currentUser!.uid;
    var t = appTranslations[appLanguage.value]!['dash']!;
    var r = appTranslations[appLanguage.value]!['rep']!;
    var p = appTranslations[appLanguage.value]!['prof']!;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Text(t['title']!, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF1A237E), elevation: 0, centerTitle: true, iconTheme: const IconThemeData(color: Colors.white),
        actions: [_statusCloudIcon(currentUserId), const SizedBox(width: 8), _languageSelector(), const SizedBox(width: 12)],
      ),
      drawer: _buildDrawer(currentUserId, r, p),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 30, left: 15, right: 15, top: 10),
            decoration: const BoxDecoration(color: Color(0xFF1A237E), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40))),
            child: _buildLiveStats(currentUserId, t), 
          ),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _quickActionCards(context, r, p),
                  _searchBar(t),
                  
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('customers').where('addedBy', isEqualTo: currentUserId).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      var docs = snapshot.data?.docs ?? [];
                      
                      return ListView.builder(
                        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.all(15), 
                        itemCount: docs.length, 
                        itemBuilder: (context, index) {
                          var customer = docs[index]; 
                          return FutureBuilder<double>(
                            future: customer.reference.collection('transactions').where('status', isEqualTo: 'pending').get().then((snap) {
                              double sum = 0;
                              for (var d in snap.docs) { sum += (d['amount'] as num).toDouble(); }
                              return sum;
                            }),
                            builder: (context, pendingShot) {
                              double pendingAmt = pendingShot.data ?? 0;
                              double bal = (customer['balance'] as num).toDouble();
                              String name = customer['name'].toString().toLowerCase();

                              if (searchQuery.isNotEmpty && !name.contains(searchQuery)) return const SizedBox();
                              
                              // पेंडिंग आणि गोळा झालेला फिल्टर सिंक
                              if (activeFilter == 'give' && pendingAmt <= 0) return const SizedBox();
                              if (activeFilter == 'get' && bal >= 0) return const SizedBox();

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12), 
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]), 
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5), 
                                  leading: _customerAvatar(customer['name']), 
                                  title: Text(customer['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), 
                                  subtitle: Text(pendingAmt > 0 ? "Pending: ₹$pendingAmt" : "Settled"), 
                                  trailing: _balanceTrailing(pendingAmt, bal, t),
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => TransactionScreen(customerId: customer.id, customerName: customer['name']))),
                                )
                              );
                            }
                          );
                        }
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _floatingAddButton(t),
    );
  }

  // --- रंगांचे स्वतंत्र लॉजिक ---
  Widget _balanceTrailing(double pending, double balance, Map<String, String> t) {
    bool hasPending = pending > 0;
    bool hasCollected = balance < 0;

    return Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
      Text("₹${hasPending ? pending.toStringAsFixed(0) : (hasCollected ? balance.abs().toStringAsFixed(0) : "0")}", 
        style: TextStyle(
          color: hasPending ? Colors.redAccent : (hasCollected ? Colors.green : Colors.grey), 
          fontWeight: FontWeight.w900, fontSize: 17
        )
      ),
      Text(
        hasPending ? "Pending" : (hasCollected ? "Collected" : "Settled"), 
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: hasPending ? Colors.redAccent : (hasCollected ? Colors.green : Colors.grey))
      )
    ]);
  }

  // --- सुधारित कार्ड विजेट (Double Click सपोर्टसह) ---
  Widget _clickableBalanceStat(String title, String amount, Color color, bool isSelected, VoidCallback onSingle, VoidCallback onDouble) { 
    return GestureDetector(
      onTap: onSingle, 
      onDoubleTap: onDouble, // डबल टॅप केल्यावर 'all' फिल्टर लागेल
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300), 
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15), 
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.2) : Colors.white.withOpacity(0.1), 
          borderRadius: BorderRadius.circular(25), 
          border: isSelected ? Border.all(color: color, width: 2) : null
        ), 
        child: Column(children: [
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 5), 
          Text(amount, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w900)),
        ])
      )
    ); 
  }

  // --- Helper Widgets (As is) ---
  Widget _statusCloudIcon(String uid) { return StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('customers').where('addedBy', isEqualTo: uid).snapshots(), builder: (context, snapshot) { bool isOnline = snapshot.connectionState == ConnectionState.active; return Container(margin: const EdgeInsets.symmetric(vertical: 8), padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(0.2))), child: Icon(isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded, color: isOnline ? Colors.greenAccent : Colors.orangeAccent, size: 18)); }); }
  Widget _languageSelector() { return Container(margin: const EdgeInsets.symmetric(vertical: 8), padding: const EdgeInsets.symmetric(horizontal: 10), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.2))), child: DropdownButton<String>(value: appLanguage.value, dropdownColor: const Color(0xFF1A237E), icon: const Icon(Icons.translate_rounded, color: Colors.white, size: 16), underline: Container(), items: appTranslations.keys.map((String lang) => DropdownMenuItem(value: lang, child: Text(lang, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)))).toList(), onChanged: (val) async { if (val != null) { setState(() { appLanguage.value = val; }); final prefs = await SharedPreferences.getInstance(); await prefs.setString('language', val); } })); }
  Widget _customerAvatar(String name) { return Container(height: 50, width: 50, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF3F51B5), Color(0xFF1A237E)]), borderRadius: BorderRadius.circular(15)), child: Center(child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)))); }
  Widget _searchBar(Map<String, String> t) { return Padding(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5), child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]), child: TextField(controller: _searchController, onChanged: (v) => setState(() => searchQuery = v.toLowerCase()), decoration: InputDecoration(hintText: _isListening ? "Listening..." : "Search customer...", prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF1A237E)), suffixIcon: IconButton(icon: Icon(_isListening ? Icons.mic : Icons.mic_none, color: _isListening ? Colors.red : Colors.grey), onPressed: _listen), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 15))))); }
  Widget _quickActionCards(BuildContext context, Map<String, String> r, Map<String, String> p) { return Padding(padding: const EdgeInsets.all(15.0), child: Row(children: [Expanded(child: _quickModuleCard(context, r['title']!, "Analyze Business", Icons.insights_rounded, const Color(0xFFE3F2FD), const Color(0xFF1E88E5), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportsScreen())))), const SizedBox(width: 12), Expanded(child: _quickModuleCard(context, p['title']!, "Edit Profile", Icons.store_rounded, const Color(0xFFF1F8E9), const Color(0xFF43A047), () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()))))])); }
  Widget _floatingAddButton(Map<String, String> t) { return Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: const Color(0xFF1A237E).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))]), child: FloatingActionButton.extended(onPressed: _showAddCustomerDialog, label: const Text("ADD CUSTOMER", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.1)), icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 26), backgroundColor: const Color(0xFF1A237E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)))); }
  Widget _buildDrawer(String uid, Map<String, String> r, Map<String, String> p) { return Drawer(backgroundColor: const Color(0xFFF8F9FE), child: Column(children: [StreamBuilder<DocumentSnapshot>(stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(), builder: (context, snapshot) { var userData = snapshot.data?.data() as Map<String, dynamic>?; String shopName = userData?['shopName'] ?? "Admin"; return Container(width: double.infinity, padding: const EdgeInsets.only(top: 60, bottom: 30, left: 20, right: 20), decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1A237E), Color(0xFF3F51B5)]), borderRadius: BorderRadius.only(bottomRight: Radius.circular(50))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [CircleAvatar(radius: 35, backgroundColor: Colors.white, child: Text(shopName[0].toUpperCase(), style: const TextStyle(fontSize: 30, color: Color(0xFF1A237E), fontWeight: FontWeight.bold))), const SizedBox(height: 15), Text(shopName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)), Text(userData?['email'] ?? "", style: const TextStyle(color: Colors.white70, fontSize: 13))])); }), const SizedBox(height: 20), _drawerBubbleTile(Icons.bar_chart_rounded, r['title']!, Colors.indigo, () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportsScreen())); }), _drawerBubbleTile(Icons.edit_note_rounded, p['title']!, Colors.blue, () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen())); }), _drawerBubbleTile(Icons.settings_suggest_rounded, "Settings", Colors.blueGrey, () { Navigator.pop(context); Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen())); }), const Spacer(), _drawerBubbleTile(Icons.logout_rounded, "Logout", Colors.redAccent, () async { await FirebaseAuth.instance.signOut(); }), const SizedBox(height: 30)])); }
  Widget _drawerBubbleTile(IconData icon, String title, Color col, VoidCallback tap) { return Container(margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]), child: ListTile(leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: col.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: col, size: 22)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)), onTap: tap)); }
  Widget _quickModuleCard(BuildContext context, String title, String sub, IconData icon, Color bg, Color iconCol, VoidCallback tap) { return InkWell(onTap: tap, child: Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(25), border: Border.all(color: iconCol.withOpacity(0.1))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconCol, size: 24)), const SizedBox(height: 12), Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: iconCol.withOpacity(0.8))), Text(sub, style: const TextStyle(fontSize: 11, color: Colors.black54))]))); }
}