import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'classe.dart';
import 'config.dart';
import 'safe_state.dart';
import 'departement.dart';
import 'etudiant.dart';

class AbsenceSummaryScreen extends StatefulWidget {
  const AbsenceSummaryScreen({super.key});

  @override
  State<AbsenceSummaryScreen> createState() => _AbsenceSummaryScreenState();
}

class _AbsenceSummaryScreenState extends State<AbsenceSummaryScreen>
    with SafeState {
  List<Departement> departements = [];
  Departement? selectedDept;
  List<Classe> classes = [];
  Classe? selectedClass;
  List<Etudiant> students = [];
  Etudiant? selectedStudent;

  List<Map<String, dynamic>> summary = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadInitialData();
  }

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> loadInitialData() async {
    setState(() => loading = true);
    try {
      final deptRes = await http.get(Uri.parse("$baseUrl/departements"));
      if (deptRes.statusCode == 200) {
        final List data = decodeBody(deptRes);
        departements = data.map((e) => Departement.fromMap(e)).toList();
        if (departements.isNotEmpty) {
          selectedDept = departements.first;
          await loadClasses();
        }
      }
    } catch (e) {
      _msg("Server unreachable");
    }
    setState(() => loading = false);
  }

  Future<void> loadClasses() async {
    final res = await http.get(Uri.parse("$baseUrl/classes"));
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      classes = data.map((e) => Classe.fromMap(e)).toList();
      if (classes.isNotEmpty) {
        selectedClass = classes.first;
        await loadStudents(selectedClass!.codClass!);
      }
    }
    setState(() {});
  }

  Future<void> loadStudents(int codClass) async {
    final res =
        await http.get(Uri.parse("$baseUrl/etudiants/classe/$codClass"));
    if (selectedClass?.codClass != codClass) return;
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      students = data.map((e) => Etudiant.fromMap(e)).toList();
      if (students.isNotEmpty) {
        selectedStudent = students.first;
        await loadSummary(selectedStudent!.id!);
      } else {
        selectedStudent = null;
        summary = [];
      }
    }
    setState(() {});
  }

  Future<void> loadSummary(int etudiantId) async {
    final res =
        await http.get(Uri.parse("$baseUrl/absences/summary/$etudiantId"));
    if (selectedStudent?.id != etudiantId) return;
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      summary = data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Absences Summary & Curve")),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Selectors
                  Row(
                    children: [
                      const Text("Class: ",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Expanded(
                          child: DropdownButton<Classe>(
                        isExpanded: true,
                        value: selectedClass,
                        items: classes
                            .map((c) => DropdownMenuItem(
                                value: c, child: Text(c.nomClass)))
                            .toList(),
                        onChanged: (c) async {
                          setState(() => selectedClass = c);
                          if (c != null) {
                            await guard(() => loadStudents(c.codClass!));
                          }
                        },
                      )),
                      const SizedBox(width: 20),
                      const Text("Student: ",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Expanded(
                          child: DropdownButton<Etudiant>(
                        isExpanded: true,
                        value: selectedStudent,
                        items: students
                            .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text("${s.nom} ${s.prenom}",
                                    overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (s) async {
                          setState(() => selectedStudent = s);
                          if (s != null) {
                            await guard(() => loadSummary(s.id!));
                          }
                        },
                      )),
                    ],
                  ),
                  const Divider(height: 20),
                  if (selectedStudent != null)
                    Card(
                      elevation: 3,
                      color: Colors.orange.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Text(
                                  "Student: ${selectedStudent!.nom} ${selectedStudent!.prenom} (NCE: ${selectedStudent!.id})",
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
                                const Chip(
                                  label: Text(
                                    "Absences Overview",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  backgroundColor: Color(0xFFEF6C00),
                                ),
                              ],
                            )),
                      ),
                    ),
                  const SizedBox(height: 15),
                  const Text("Absences Summary Table",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  // Table
                  Table(
                    border: TableBorder.all(color: Colors.grey.shade300),
                    columnWidths: const {
                      0: FlexColumnWidth(2),
                      1: FlexColumnWidth(1)
                    },
                    children: [
                      const TableRow(
                        decoration: BoxDecoration(color: Color(0xFFEF6C00)),
                        children: [
                          Padding(
                              padding: EdgeInsets.all(10.0),
                              child: Text("CodMat",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                          Padding(
                              padding: EdgeInsets.all(10.0),
                              child: Text("Total NHA (Hours)",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                        ],
                      ),
                      ...summary.map((row) => TableRow(
                            children: [
                              Padding(
                                  padding: const EdgeInsets.all(10.0),
                                  child: Text(row["codMat"].toString(),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w500))),
                              Padding(
                                  padding: const EdgeInsets.all(10.0),
                                  child: Text(
                                      "${row["totalNha"].toString()} hrs",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFFEF6C00)))),
                            ],
                          )),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text("Absences Representation Curve",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: summary.isEmpty
                        ? const Center(child: Text("No summary data available"))
                        : CustomPaint(
                            size: const Size(double.infinity, 220),
                            painter: AbsenceChartPainter(summary),
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}

class AbsenceChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;
  AbsenceChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = const Color(0xFFEF6C00) // ISET Orange
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = const Color(0xFF2E7D32) // ISET Green
      ..style = PaintingStyle.fill;

    double minVal = data
        .map((e) => (e["totalNha"] ?? 0.0).toDouble())
        .reduce((a, b) => a < b ? a : b);
    double maxVal = data
        .map((e) => (e["totalNha"] ?? 0.0).toDouble())
        .reduce((a, b) => a > b ? a : b);

    if (minVal == maxVal) {
      minVal = 0.0;
      maxVal = maxVal == 0 ? 5.0 : maxVal * 1.5;
    } else {
      double padding = (maxVal - minVal) * 0.3;
      minVal = (minVal - padding).clamp(0.0, double.infinity);
      maxVal = maxVal + padding;
    }

    final path = Path();
    double stepX = (size.width - 60) / (data.length > 1 ? data.length - 1 : 1);

    for (int i = 0; i < data.length; i++) {
      double val = (data[i]["totalNha"] ?? 0.0).toDouble();
      double x = 30 + (data.length > 1 ? stepX * i : stepX / 2);
      double normalizedY = (val - minVal) / (maxVal - minVal);
      double y = size.height - 40 - normalizedY * (size.height - 80);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 6, dotPaint);

      // Draw value text above dot
      final valSpan = TextSpan(
        text: "${val}h",
        style: const TextStyle(
            color: Colors.black87, fontSize: 10, fontWeight: FontWeight.bold),
      );
      final valPainter =
          TextPainter(text: valSpan, textDirection: TextDirection.ltr);
      valPainter.layout();
      valPainter.paint(canvas, Offset(x - 10, y - 18));

      // Draw label below
      final textSpan = TextSpan(
        text: data[i]["codMat"].toString(),
        style: const TextStyle(
            color: Colors.black54, fontSize: 11, fontWeight: FontWeight.bold),
      );
      final textPainter =
          TextPainter(text: textSpan, textDirection: TextDirection.ltr);
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - 12, size.height - 22));
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
