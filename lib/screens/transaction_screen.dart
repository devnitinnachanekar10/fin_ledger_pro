import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart'; 
import 'package:path_provider/path_provider.dart'; 
import 'dart:io';
import '../main.dart';

class TransactionScreen extends StatefulWidget {
  final String customerId;
  final String customerName;

  const TransactionScreen({super.key, required this.customerId, required this.customerName});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  String _selectedLang = appLanguage.value;

  final Map<String, Map<String, String>> _localized = {
    'English': {
      'gave': 'YOU GAVE',
      'got': 'YOU GOT',
      'remark': 'Remark',
      'amount': 'Amount',
      'save': 'SAVE',
      'cancel': 'Cancel',
      'no_trans': 'No transactions yet.',
      'bal_label': 'BALANCE STATUS',
      'edit_title': 'Edit Customer',
      'invoice': 'INVOICE / BILL',
      'update': 'UPDATE',
    },
    'Marathi': {
      'gave': 'तुम्ही दिले',
      'got': 'तुम्हाला मिळाले',
      'remark': 'टिपणी (Remark)',
      'amount': 'रक्कम',
      'save': 'जतन करा',
      'cancel': 'रद्द करा',
      'no_trans': 'अद्याप कोणतेही व्यवहार नाहीत.',
      'bal_label': 'हिशोब स्थिती',
      'edit_title': 'माहिती बदला',
      'invoice': 'बील / इनव्हॉइस',
      'update': 'अपडेट करा',
    }
  };

  @override
  void initState() {
    super.initState();
    _selectedLang = appLanguage.value;
  }

  // --- १. व्हॉट्सॲप शेअरिंग फिक्स (मेसेज आणि पीडीएफ दोन्ही जाण्यासाठी) ---
  Future<void> _shareBillViaWhatsApp(String phone, String name, double pendingAmount) async {
    if (pendingAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("All dues are cleared!")));
      return;
    }

    try {
      // डेटा मिळवणे
      var userDoc = await FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser!.uid).get();
      String upiId = userDoc.data()?['upiId'] ?? "7058927238@kotak811"; 
      String shopName = userDoc.data()?['shopName'] ?? "FinLedgerPro";
      String upiLink = "upi://pay?pa=$upiId&pn=${Uri.encodeComponent(shopName)}&am=$pendingAmount&cu=INR";

      // मेसेज तयार करणे
      String msg = "🔔 *PAYMENT REMINDER* 🔔\n\n"
          "Hello *$name*,\n"
          "Your pending balance at *$shopName* is ₹$pendingAmount.\n\n"
          "💳 *Pay via UPI:* $upiLink\n\n"
          "I am also sending the bill PDF. Thank you! 🙏";

      // PDF फाईल तयार करणे
      var transSnap = await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).collection('transactions').get();
      final pdfFile = await _createPDFFile(widget.customerName, pendingAmount, transSnap.docs);

      // पाऊल १: टेक्स्ट मेसेज पाठवणे
      String cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanPhone.length == 10) cleanPhone = "91$cleanPhone";
      String waUrl = "https://wa.me/$cleanPhone?text=${Uri.encodeComponent(msg)}";

      if (await canLaunchUrl(Uri.parse(waUrl))) {
        await launchUrl(Uri.parse(waUrl), mode: LaunchMode.externalApplication);
        
        // पाऊल २: मेसेज पाठवल्यावर १ सेकंदाने PDF शेअरिंग डायलॉग उघडणे
        Future.delayed(const Duration(seconds: 1), () async {
          await Share.shareXFiles([XFile(pdfFile.path)], text: "Invoice for $name");
        });
      }

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // PDF फाईल तयार करण्यासाठी अंतर्गत फंक्शन
  Future<File> _createPDFFile(String custName, double balance, List<QueryDocumentSnapshot> transactions) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text("INVOICE / BILL", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
                pw.Text("Date: ${DateFormat('dd-MM-yyyy').format(DateTime.now())}"),
              ]),
              pw.SizedBox(height: 10),
              pw.Text("Customer Name: $custName", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.Divider(thickness: 2),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo900),
                headers: ['Date', 'Remark', 'Status', 'Type', 'Amount'],
                data: transactions.map((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  DateTime date = (data['timestamp'] as Timestamp).toDate();
                  bool isPending = data['status'] == 'pending';
                  return [
                    DateFormat('dd MMM yyyy').format(date),
                    data['remark'] ?? "-",
                    isPending ? "PENDING" : "PAID / CLEAR",
                    data['isCredit'] ? "Debit (Gave)" : "Credit (Got)",
                    "Rs. ${data['amount']}"
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 30),
              pw.Divider(),
              pw.Align(alignment: pw.Alignment.centerRight, child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text("TOTAL ACCOUNT BALANCE", style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                pw.Text("Rs. ${balance.abs().toStringAsFixed(2)}", 
                  style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: balance > 0 ? PdfColors.red : PdfColors.green)),
                pw.Text(balance > 0 ? "Status: DUE" : "Status: CLEARED", 
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: balance > 0 ? PdfColors.red : PdfColors.green)),
              ])),
            ],
          );
        },
      ),
    );
    
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/Invoice_${custName.replaceAll(' ', '_')}.pdf');
    return await file.writeAsBytes(await pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    var t = _localized[_selectedLang]!;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Text(widget.customerName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A237E), elevation: 0, iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active_rounded), 
            onPressed: () async {
              var pendingDocs = await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).collection('transactions').where('status', isEqualTo: 'pending').get();
              double totalPending = 0;
              for (var doc in pendingDocs.docs) { totalPending += (doc['amount'] as num).toDouble(); }
              var doc = await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).get();
              if (doc.exists) _shareBillViaWhatsApp(doc['phone'], doc['name'], totalPending);
            }
          ),
          IconButton(icon: const Icon(Icons.file_download_outlined), onPressed: () async {
            var transSnap = await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).collection('transactions').get();
            var custSnap = await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).get();
            if (transSnap.docs.isNotEmpty) {
              final pdfFile = await _createPDFFile(widget.customerName, (custSnap['balance'] as num).toDouble(), transSnap.docs);
              await Printing.layoutPdf(onLayout: (format) async => pdfFile.readAsBytesSync());
            }
          }),
          IconButton(icon: const Icon(Icons.edit_note_rounded), onPressed: () async {
            var doc = await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).get();
            _showEditCustomerDialog(doc['name'], doc['phone']);
          }),
          IconButton(icon: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent), onPressed: () => _deleteCustomer(context)),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity, padding: const EdgeInsets.only(bottom: 40, top: 10),
            decoration: const BoxDecoration(color: Color(0xFF1A237E), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(50), bottomRight: Radius.circular(50))),
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('customers').doc(widget.customerId).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || !snapshot.data!.exists) return const SizedBox();
                double balance = (snapshot.data!['balance'] as num).toDouble();
                return Column(children: [
                  Text(t['bal_label']!, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Text("₹${balance.abs().toStringAsFixed(0)}", 
                    style: TextStyle(color: balance > 0 ? Colors.redAccent : (balance < 0 ? Colors.greenAccent : Colors.white), fontSize: 42, fontWeight: FontWeight.w900)),
                ]);
              },
            ),
          ),
          Expanded(child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('customers').doc(widget.customerId).collection('transactions').orderBy('timestamp', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text(t['no_trans']!));
              return ListView.builder(
                padding: const EdgeInsets.all(20), itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  var docSnap = snapshot.data!.docs[index];
                  var trans = docSnap.data() as Map<String, dynamic>;
                  bool isCredit = trans['isCredit'];
                  bool isPending = trans['status'] == 'pending';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 15),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]),
                    child: ListTile(
                      onTap: isPending ? () => _markTransactionAsCompleted(docSnap.id, (trans['amount'] as num).toDouble(), isCredit) : null,
                      leading: Icon(isPending ? Icons.hourglass_top_rounded : (isCredit ? Icons.arrow_upward : Icons.arrow_downward), color: isCredit ? Colors.red : Colors.green),
                      title: Text(trans['remark'] ?? "Transaction", style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(isPending ? "TAP TO CLEAR" : "DONE"),
                      trailing: Text("₹${trans['amount']}", style: TextStyle(fontWeight: FontWeight.w900, color: isCredit ? Colors.red : Colors.green)),
                    ),
                  );
                },
              );
            },
          )),
          Container(
            padding: const EdgeInsets.all(25), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(40))),
            child: Row(children: [
              Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))), onPressed: () => _openTransactionDialog(context, true), child: Text(t['gave']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
              const SizedBox(width: 15),
              Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.green, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))), onPressed: () => _openTransactionDialog(context, false), child: Text(t['got']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
            ]),
          ),
        ],
      ),
    );
  }

  void _showEditCustomerDialog(String currentName, String currentPhone) {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);
    var t = _localized[_selectedLang]!;
    showDialog(context: context, builder: (context) => AlertDialog(title: Text(t['edit_title']!), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: nameController, decoration: const InputDecoration(labelText: "Name")), TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: "Phone"))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(t['cancel']!)), ElevatedButton(onPressed: () async { await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).update({'name': nameController.text.trim(), 'phone': phoneController.text.trim()}); if (mounted) Navigator.pop(context); }, child: Text(t['update']!))]));
  }

  Future<void> _markTransactionAsCompleted(String transId, double amount, bool isCredit) async {
    if (!isCredit) return;
    await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).collection('transactions').doc(transId).update({'status': 'completed'});
    await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).update({'balance': FieldValue.increment(-amount)});
  }

  void _deleteCustomer(BuildContext context) {
    showDialog(context: context, builder: (context) => AlertDialog(title: const Text("Delete Customer?"), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(onPressed: () async { await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).delete(); Navigator.pop(context); Navigator.pop(context); }, child: const Text("Delete"))]));
  }

  void _openTransactionDialog(BuildContext context, bool isGave) {
    final amountController = TextEditingController();
    final remarkController = TextEditingController();
    showDialog(context: context, builder: (context) => AlertDialog(title: Text(isGave ? "YOU GAVE" : "YOU GOT"), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: amountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Amount")), TextField(controller: remarkController, decoration: const InputDecoration(labelText: "Remark"))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")), ElevatedButton(onPressed: () async { if(amountController.text.isNotEmpty){ double amt = double.parse(amountController.text); await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).collection('transactions').add({'amount': amt, 'isCredit': isGave, 'remark': remarkController.text, 'status': isGave ? 'pending' : 'completed', 'timestamp': FieldValue.serverTimestamp()}); if(!isGave) await FirebaseFirestore.instance.collection('customers').doc(widget.customerId).update({'balance': FieldValue.increment(-amt)}); Navigator.pop(context); } }, child: const Text("Save"))]));
  }
}