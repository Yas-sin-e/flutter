import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'absence.dart';
import 'classe.dart';
import 'config.dart';
import 'safe_state.dart';
import 'departement.dart';
import 'etudiant.dart';
import 'matiere.dart';

class AbsenceScreen extends StatefulWidget {
  const AbsenceScreen({super.key});

  @override
  State<AbsenceScreen> createState() => _AbsenceScreenState();
}

class _AbsenceScreenState extends State<AbsenceScreen> with SafeState {
  List<Departement> departements = [];
  Departement? selectedDept;

  List<Classe> classes = [];
  Classe? selectedClass;

  List<Etudiant> students = [];
  Etudiant? selectedStudent;

  List<Matiere> matieres = [];

  List<Absence> absences = [];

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
      final matRes = await http.get(Uri.parse("$baseUrl/matieres"));

      if (deptRes.statusCode == 200) {
        final List data = decodeBody(deptRes);
        departements = data.map((e) => Departement.fromMap(e)).toList();
        if (departements.isNotEmpty) {
          selectedDept = departements.first;
          await loadClassesForDept(selectedDept!.codDept!);
        }
      }
      if (matRes.statusCode == 200) {
        final List data = decodeBody(matRes);
        matieres = data.map((e) => Matiere.fromMap(e)).toList();
      }
    } catch (e) {
      _msg("Server unreachable");
    }
    setState(() => loading = false);
  }

  Future<void> loadClassesForDept(int codDept) async {
    final res = await http.get(Uri.parse("$baseUrl/classes"));
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      if (selectedDept?.codDept != codDept) return;
      // Classes without department stay visible everywhere.
      classes = data
          .map((e) => Classe.fromMap(e))
          .where(
              (c) => c.departement == null || c.departement!.codDept == codDept)
          .toList();
      if (classes.isNotEmpty) {
        selectedClass = classes.first;
        await loadStudentsForClass(selectedClass!.codClass!);
      } else {
        selectedClass = null;
        selectedStudent = null;
        students = [];
        absences = [];
      }
    }
    setState(() {});
  }

  Future<void> loadStudentsForClass(int codClass) async {
    final res =
        await http.get(Uri.parse("$baseUrl/etudiants/classe/$codClass"));
    if (selectedClass?.codClass != codClass) return;
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      students = data.map((e) => Etudiant.fromMap(e)).toList();
      selectedStudent = students.isEmpty ? null : students.first;
      absences = [];
      await loadAbsences();
    }
    setState(() {});
  }

  /// Loads the absences of the selected student.
  Future<void> loadAbsences() async {
    final student = selectedStudent;
    if (student == null) return;
    final res =
        await http.get(Uri.parse("$baseUrl/absences/etudiant/${student.id}"));
    // Ignore an answer that arrives after the selection changed.
    if (selectedStudent != student) return;
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      absences = data.map((e) => Absence.fromMap(e)).toList();
    } else {
      absences = [];
      _msg(errorMessage(res, "Loading failed"));
    }
    setState(() {});
  }

  Future<bool> _confirmAction(String title, String message) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  Future<void> saveAbsence(Absence a) async {
    final isNew = a.id == null;
    final uri =
        Uri.parse(isNew ? "$baseUrl/absences" : "$baseUrl/absences/${a.id}");
    final headers = {'Content-Type': 'application/json'};
    final body = json.encode(a.toMap());
    final res = isNew
        ? await http.post(uri, headers: headers, body: body)
        : await http.put(uri, headers: headers, body: body);
    if (res.statusCode == 200 || res.statusCode == 201) {
      await loadAbsences();
    } else {
      _msg(errorMessage(res, "Save failed"));
    }
  }

  Future<void> removeAbsence(Absence a) async {
    final confirm = await _confirmAction(
      "Confirm Delete",
      "Are you sure you want to delete this absence record?",
    );
    if (!confirm) return;

    final res = await http.delete(Uri.parse("$baseUrl/absences/${a.id}"));
    if (res.statusCode == 200) {
      await loadAbsences();
    } else {
      _msg(errorMessage(res, "Delete failed"));
    }
  }

  Future<void> openAbsenceForm([Absence? existing]) async {
    if (students.isEmpty) {
      _msg("No students in this class");
      return;
    }
    if (matieres.isEmpty) {
      _msg("No subjects available");
      return;
    }

    Matiere? dialogMat = existing?.matiere ?? matieres.first;
    Etudiant? dialogStudent =
        existing?.etudiant ?? selectedStudent ?? students.first;
    final nhaCtrl =
        TextEditingController(text: existing?.nha.toString() ?? "1.5");
    final dateCtrl = TextEditingController(
        text: existing?.dateA ??
            DateTime.now().toIso8601String().substring(0, 10));
    final isNew = existing == null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isNew
              ? "Add Absence (Class: ${selectedClass?.nomClass ?? ''})"
              : "Edit Absence"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InputDecorator(
                  decoration:
                      const InputDecoration(labelText: "Student (Class)"),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Etudiant>(
                      isDense: true,
                      isExpanded: true,
                      value: dialogStudent,
                      items: students
                          .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text("${s.nom} ${s.prenom}",
                                  overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (s) => setDialogState(() => dialogStudent = s),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                InputDecorator(
                  decoration: const InputDecoration(labelText: "Subject"),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Matiere>(
                      isDense: true,
                      isExpanded: true,
                      value: dialogMat,
                      items: matieres
                          .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text("${m.codMat} - ${m.intMat}",
                                  overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (m) => setDialogState(() => dialogMat = m),
                    ),
                  ),
                ),
                TextField(
                  controller: nhaCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: "NHA (Hours, min 1.5) *",
                      hintText: "Required"),
                ),
                TextField(
                  controller: dateCtrl,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: "Date (yyyy-MM-dd) *",
                    hintText: "Required",
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today,
                          color: Colors.purple),
                      onPressed: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.tryParse(dateCtrl.text) ??
                              DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          String formatted =
                              "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                          setDialogState(() => dateCtrl.text = formatted);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel")),
            ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Save")),
          ],
        ),
      ),
    );

    if (ok == true && dialogMat != null && dialogStudent != null) {
      final nhaStr = nhaCtrl.text.trim();
      final dateStr = dateCtrl.text.trim();

      if (nhaStr.isEmpty || dateStr.isEmpty) {
        _msg("Please fill in all required fields (NHA and Date)");
        return;
      }

      double? nhaVal = double.tryParse(nhaStr);
      if (nhaVal == null || nhaVal < 1.5) {
        _msg("Error: Minimum NHA (absence hours) is 1.5 h");
        return;
      }

      final confirm = await _confirmAction(
        isNew ? "Confirm Add" : "Confirm Modification",
        isNew
            ? "Are you sure you want to add this absence ($nhaVal hours) for ${dialogStudent?.nom} ${dialogStudent?.prenom} in ${dialogMat?.codMat}?"
            : "Are you sure you want to modify this absence ($nhaVal hours)?",
      );
      if (!confirm) return;

      final abs = Absence(id: existing?.id, nha: 0.0);
      abs.matiere = dialogMat;
      abs.nha = nhaVal;
      abs.dateA = dateStr;
      abs.etudiant = dialogStudent;
      await guard(() => saveAbsence(abs));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage Absences")),
      floatingActionButton: students.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => openAbsenceForm(),
              icon: const Icon(Icons.add),
              label: const Text("Add Absence"),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Department & Class Selection Row
                  Row(
                    children: [
                      Expanded(
                        child: InputDecorator(
                          decoration: const InputDecoration(
                              labelText: "Department", isDense: true),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<Departement>(
                              isDense: true,
                              isExpanded: true,
                              value: selectedDept,
                              items: departements
                                  .map((d) => DropdownMenuItem(
                                      value: d,
                                      child: Text(d.nomDept,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (d) async {
                                setState(() => selectedDept = d);
                                if (d != null) {
                                  await guard(
                                      () => loadClassesForDept(d.codDept!));
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InputDecorator(
                          decoration: const InputDecoration(
                              labelText: "Class", isDense: true),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<Classe>(
                              isDense: true,
                              isExpanded: true,
                              value: selectedClass,
                              items: classes
                                  .map((c) => DropdownMenuItem(
                                      value: c, child: Text(c.nomClass)))
                                  .toList(),
                              onChanged: (c) async {
                                setState(() => selectedClass = c);
                                if (c != null) {
                                  await guard(
                                      () => loadStudentsForClass(c.codClass!));
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // 2. Student
                  InputDecorator(
                    decoration: const InputDecoration(
                        labelText: "Student", isDense: true),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<Etudiant>(
                        isDense: true,
                        isExpanded: true,
                        value: selectedStudent,
                        items: students
                            .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text("${s.nom} ${s.prenom}",
                                    overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (s) async {
                          setState(() {
                            selectedStudent = s;
                            absences = [];
                          });
                          await guard(loadAbsences);
                        },
                      ),
                    ),
                  ),
                  const Divider(height: 24),
                  // Header card
                  if (selectedClass != null)
                    Card(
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
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Class: ${selectedClass!.nomClass}",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15),
                                    ),
                                    Text(
                                      "Student: ${selectedStudent == null ? '-' : '${selectedStudent!.nom} ${selectedStudent!.prenom}'} | ${absences.length} absence(s), ${absences.fold<double>(0, (t, a) => t + a.nha)} hrs",
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ],
                                ),
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.add_alert, size: 16),
                                  label: const Text("Record Absence"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFEF6C00),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () => openAbsenceForm(),
                                ),
                              ],
                            )),
                      ),
                    ),
                  const SizedBox(height: 10),
                  const Text("Absences List",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  // Absences Table
                  Expanded(
                    child: absences.isEmpty
                        ? const Center(
                            child:
                                Text("No absences recorded for this student"))
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 80),
                            itemCount: absences.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (_, i) {
                              final abs = absences[i];
                              return ListTile(
                                leading: const Icon(Icons.event_busy,
                                    color: Colors.red),
                                title: Text(
                                    "${abs.etudiant?.nom ?? ''} ${abs.etudiant?.prenom ?? ''}"),
                                subtitle: Text(
                                    "${abs.matiere?.intMat ?? abs.matiere?.codMat}\nDate: ${abs.dateA} | NHA: ${abs.nha} hrs"),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () => openAbsenceForm(abs),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () =>
                                          guard(() => removeAbsence(abs)),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}
