import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:fl_chart/fl_chart.dart';
import '../main.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  // --- १. रिअल-टाइम ग्लोबल स्टॅट्स स्ट्रीम (अचूक बेरीज) ---
  Stream<Map<String, double>> _getGlobalStats(String uid) {
    return FirebaseFirestore.instance
        .collection('customers')
        .where('addedBy', isEqualTo: uid)
        .snapshots()
        .asyncMap((custSnap) async {
      double totalPending = 0;
      double totalCollected = 0;

      for (var doc in custSnap.docs) {
        // प्रत्येक ग्राहकाचे 'pending' व्यवहार मोजणे
        var pendingTrans = await doc.reference
            .collection('transactions')
            .where('status', isEqualTo: 'pending')
            .get();
        for (var t in pendingTrans.docs) {
          totalPending += (t['amount'] as num).toDouble();
        }

        // गोळा झालेला हिशोब (Settled Balance)
        double bal = (doc['balance'] as num).toDouble();
        if (bal < 0) totalCollected += bal.abs();
      }
      return {'pending': totalPending, 'collected': totalCollected};
    });
  }

  // --- Professional Monthly Report PDF (Updated) ---
  Future<void> _generateMonthlyReportPDF(
      Map<String, dynamic> shopData, double collected, double pending, List<Map<String, dynamic>> customers) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(shopData['shopName'] ?? "FinLedgerPro", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.Text("Monthly Business Report - ${DateFormat('MMMM yyyy').format(DateTime.now())}"),
              pw.Divider(),
              pw.SizedBox(height: 20),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("COLLECTED: Rs. $collected", style: pw.TextStyle(color: PdfColors.green, fontWeight: pw.FontWeight.bold)),
                  pw.Text("PENDING: Rs. $pending", style: pw.TextStyle(color: PdfColors.red, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo900),
                headers: ['Customer Name', 'Status', 'Amount'],
                data: customers.map((c) => [
                  c['name'],
                  c['pAmt'] > 0 ? "Pending" : "Settled",
                  "Rs. ${c['pAmt'] > 0 ? c['pAmt'] : c['bal'].abs()}"
                ]).toList(),
              ),
            ],
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    String currentUserId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text("Reports & Analytics", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A237E), elevation: 0, iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<Map<String, double>>(
        stream: _getGlobalStats(currentUserId),
        builder: (context, statsSnapshot) {
          if (!statsSnapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          double p = statsSnapshot.data!['pending']!;
          double c = statsSnapshot.data!['collected']!;

          return SingleChildScrollView(
            child: Column(
              children: [
                // Header Month Bubble
                Container(
                  height: 60, width: double.infinity,
                  decoration: const BoxDecoration(color: Color(0xFF1A237E), borderRadius: BorderRadius.only(bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40))),
                  child: Center(child: Text(DateFormat('MMMM yyyy').format(DateTime.now()), style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold))),
                ),

                // Updated Stat Cards
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(child: _buildGlossyStatCard("COLLECTED", "₹${c.toStringAsFixed(0)}", Colors.green)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildGlossyStatCard("PENDING", "₹${p.toStringAsFixed(0)}", Colors.redAccent)),
                    ],
                  ),
                ),

                // Updated Analysis Chart
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20)]),
                  child: Column(
                    children: [
                      const Text("Business Overview", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF1A237E))),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 200,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: (p > c ? p : c) * 1.5,
                            barGroups: [
                              BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: c, color: Colors.green, width: 30)]),
                              BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: p, color: Colors.redAccent, width: 30)]),
                            ],
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, m) => Text(v == 0 ? "COLLECTED" : "PENDING", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)))),
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            gridData: const FlGridData(show: false), borderData: FlBorderData(show: false),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // Professional Download Button
                _buildDownloadButton(currentUserId, c, p),
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDownloadButton(String uid, double c, double p) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        onTap: () async {
          var userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
          var custs = await FirebaseFirestore.instance.collection('customers').where('addedBy', isEqualTo: uid).get();
          List<Map<String, dynamic>> list = [];
          for (var doc in custs.docs) {
            var pSnap = await doc.reference.collection('transactions').where('status', isEqualTo: 'pending').get();
            double pAmt = 0;
            for (var t in pSnap.docs) pAmt += (t['amount'] as num).toDouble();
            list.add({'name': doc['name'], 'bal': doc['balance'], 'pAmt': pAmt});
          }
          if (userDoc.exists) _generateMonthlyReportPDF(userDoc.data()!, c, p, list);
        },
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1A237E), Color(0xFF3F51B5)]), borderRadius: BorderRadius.circular(25)),
          child: const Row(children: [
            CircleAvatar(backgroundColor: Colors.white24, child: Icon(Icons.picture_as_pdf_rounded, color: Colors.white)),
            SizedBox(width: 15),
            Expanded(child: Text("Download Full Report", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 18),
          ]),
        ),
      ),
    );
  }

  Widget _buildGlossyStatCard(String title, String amount, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25), border: Border.all(color: color.withOpacity(0.1), width: 2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(color: color.withOpacity(0.7), fontWeight: FontWeight.bold, fontSize: 12)),
        const SizedBox(height: 8),
        Text(amount, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}