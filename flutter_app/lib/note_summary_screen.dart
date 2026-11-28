import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'classe.dart';
import 'config.dart';
import 'safe_state.dart';
import 'departement.dart';
import 'etudiant.dart';
import 'note.dart';

class NoteSummaryScreen extends StatefulWidget {
  const NoteSummaryScreen({super.key});

  @override
  State<NoteSummaryScreen> createState() => _NoteSummaryScreenState();
}

class _NoteSummaryScreenState extends State<NoteSummaryScreen> with SafeState {
  List<Departement> departements = [];
  Departement? selectedDept;
  List<Classe> classes = [];
  Classe? selectedClass;
  List<Etudiant> students = [];
  Etudiant? selectedStudent;

  List<Note> notes = [];
  double moyenneGenerale = 0.0;

  /// ClassMat coefficients of the selected class, by codMat.
  Map<String, double> classCoefs = {};

  /// Coefficient of the class (ClassMat), or the default one of the subject.
  double coefOf(Note n) =>
      classCoefs[n.matiere?.codMat] ?? n.matiere?.coef ?? 2.0;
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
    try {
      final res = await http.get(Uri.parse("$baseUrl/classes"));
      if (res.statusCode == 200) {
        final List data = decodeBody(res);
        classes = data.map((e) => Classe.fromMap(e)).toList();
        if (classes.isNotEmpty) {
          selectedClass = classes.first;
          await loadStudents(selectedClass!.codClass!);
        }
      }
    } catch (_) {
      _msg("Server unreachable");
    }
    setState(() {});
  }

  Future<void> loadStudents(int codClass) async {
    try {
      final coefRes =
          await http.get(Uri.parse("$baseUrl/classmats/classe/$codClass"));
      if (selectedClass?.codClass != codClass) return;
      classCoefs = {};
      if (coefRes.statusCode == 200) {
        for (final cm in decodeBody(coefRes)) {
          final codMat = cm["matiere"]?["codMat"];
          if (codMat != null) classCoefs[codMat] = (cm["coef"] ?? 0).toDouble();
        }
      } else {
        _msg(errorMessage(coefRes, "Class coefficients not loaded"));
      }
      final res =
          await http.get(Uri.parse("$baseUrl/etudiants/classe/$codClass"));
      if (selectedClass?.codClass != codClass) return;
      if (res.statusCode == 200) {
        final List data = decodeBody(res);
        students = data.map((e) => Etudiant.fromMap(e)).toList();
        if (students.isNotEmpty) {
          selectedStudent = students.first;
          await loadNotes(selectedStudent!.id!);
        } else {
          selectedStudent = null;
          notes = [];
          moyenneGenerale = 0.0;
        }
      }
    } catch (_) {
      _msg("Server unreachable");
    }
    setState(() {});
  }

  Future<void> loadNotes(int etudiantId) async {
    try {
      final res =
          await http.get(Uri.parse("$baseUrl/notes/etudiant/$etudiantId"));
      if (selectedStudent?.id != etudiantId) return;
      if (res.statusCode == 200) {
        final List data = decodeBody(res);
        notes = data.map((e) => Note.fromMap(e)).toList();
      }
    } catch (_) {
      // Offline / Local Frontend Calculation
    }

    // Calculate Moyenne & Moyenne Générale 100% in the Frontend
    if (notes.isNotEmpty) {
      double sumWeighted = 0;
      double sumCoef = 0;
      for (var n in notes) {
        n.moyenne = n.computedMoyenne;
        final coef = coefOf(n);
        sumWeighted += n.moyenne * coef;
        sumCoef += coef;
      }
      moyenneGenerale = sumCoef > 0
          ? double.parse((sumWeighted / sumCoef).toStringAsFixed(2))
          : 0.0;
    } else {
      moyenneGenerale = 0.0;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Notes Summary & Weighted Average")),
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
                            await guard(() => loadNotes(s.id!));
                          }
                        },
                      )),
                    ],
                  ),
                  const Divider(height: 20),
                  if (selectedStudent != null)
                    Card(
                      elevation: 3,
                      color: Colors.green.shade50,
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
                                  "Student: ${selectedStudent!.nom} ${selectedStudent!.prenom}\nClass: ${selectedClass?.nomClass ?? ''} | Dept: ${selectedClass?.departement?.nomDept ?? '-'}",
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
                                Chip(
                                  label: Text(
                                    "Moyenne Générale: $moyenneGenerale / 20",
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  backgroundColor: const Color(0xFF2E7D32),
                                ),
                              ],
                            )),
                      ),
                    ),
                  const SizedBox(height: 15),
                  const Text("Notes Breakdown & Coefficients",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  // Table matching whiteboard structure
                  Table(
                    border: TableBorder.all(color: Colors.grey),
                    columnWidths: const {
                      0: FlexColumnWidth(1.5),
                      1: FlexColumnWidth(1),
                      2: FlexColumnWidth(1),
                      3: FlexColumnWidth(1),
                      4: FlexColumnWidth(1),
                      5: FlexColumnWidth(1),
                      6: FlexColumnWidth(1.2),
                    },
                    children: [
                      const TableRow(
                        decoration: BoxDecoration(color: Color(0xFF2E7D32)),
                        children: [
                          Padding(
                              padding: EdgeInsets.all(6.0),
                              child: Text("CodMat",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                          Padding(
                              padding: EdgeInsets.all(6.0),
                              child: Text("Coef",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                          Padding(
                              padding: EdgeInsets.all(6.0),
                              child: Text("TP1",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                          Padding(
                              padding: EdgeInsets.all(6.0),
                              child: Text("TP2",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                          Padding(
                              padding: EdgeInsets.all(6.0),
                              child: Text("DS",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                          Padding(
                              padding: EdgeInsets.all(6.0),
                              child: Text("Examen",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                          Padding(
                              padding: EdgeInsets.all(6.0),
                              child: Text("Moyenne",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold))),
                        ],
                      ),
                      ...notes.map((n) {
                        return TableRow(
                          children: [
                            Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(n.matiere?.codMat ?? "")),
                            Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(coefOf(n).toString())),
                            Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(Note.usesTp(n.matiere)
                                    ? n.tp1.toString()
                                    : "-")),
                            Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(Note.usesTp(n.matiere)
                                    ? n.tp2.toString()
                                    : "-")),
                            Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(Note.usesExam(n.matiere)
                                    ? n.ds.toString()
                                    : "-")),
                            Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(Note.usesExam(n.matiere)
                                    ? n.examen.toString()
                                    : "-")),
                            Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(n.moyenne.toString(),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2E7D32)))),
                          ],
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text("Grades Representation Curve",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: notes.isEmpty
                        ? const Center(
                            child: Text("No notes summary data available"))
                        : CustomPaint(
                            size: const Size(double.infinity, 200),
                            painter: NoteChartPainter(notes),
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}

class NoteChartPainter extends CustomPainter {
  final List<Note> data;
  NoteChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFEF6C00) // ISET Orange
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = const Color(0xFF2E7D32) // ISET Green
      ..style = PaintingStyle.fill;

    if (data.isEmpty) return;

    double maxVal = 20.0;

    final path = Path();
    double stepX = size.width / (data.length + 1);

    for (int i = 0; i < data.length; i++) {
      double val = data[i].moyenne;
      double x = stepX * (i + 1);
      double y = size.height - (val / maxVal) * (size.height - 40) - 20;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 6, dotPaint);

      // Draw label
      final textSpan = TextSpan(
        text: data[i].matiere?.codMat ?? '',
        style: const TextStyle(
            color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
          canvas, Offset(x - textPainter.width / 2, size.height - 15));

      // Draw value above the dot
      final valPainter = TextPainter(
        text: TextSpan(
          text: "$val",
          style: const TextStyle(
              color: Colors.black87, fontSize: 10, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      valPainter.paint(canvas, Offset(x - valPainter.width / 2, y - 20));
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
