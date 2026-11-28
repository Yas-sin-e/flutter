import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'classe.dart';
import 'config.dart';
import 'safe_state.dart';
import 'departement.dart';
import 'etudiant.dart';
import 'matiere.dart';
import 'note.dart';

class NoteScreen extends StatefulWidget {
  const NoteScreen({super.key});

  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> with SafeState {
  List<Departement> departements = [];
  Departement? selectedDept;
  List<Classe> classes = [];
  Classe? selectedClass;
  List<Etudiant> students = [];
  Etudiant? selectedStudent;

  List<Note> notes = [];
  List<Matiere> matieres = [];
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
          await loadClasses();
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
        await loadNotes(selectedStudent!.id!);
      } else {
        selectedStudent = null;
        notes = [];
      }
    }
    setState(() {});
  }

  Future<void> loadNotes(int etudiantId) async {
    final res =
        await http.get(Uri.parse("$baseUrl/notes/etudiant/$etudiantId"));
    if (selectedStudent?.id != etudiantId) return;
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      notes = data.map((e) => Note.fromMap(e)).toList();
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

  Future<void> saveNote(Note n) async {
    final isNew = n.id == null;
    final uri = Uri.parse(isNew ? "$baseUrl/notes" : "$baseUrl/notes/${n.id}");
    final headers = {'Content-Type': 'application/json'};
    final body = json.encode(n.toMap());
    final res = isNew
        ? await http.post(uri, headers: headers, body: body)
        : await http.put(uri, headers: headers, body: body);
    if (res.statusCode == 200 || res.statusCode == 201) {
      if (selectedStudent != null) {
        await loadNotes(selectedStudent!.id!);
      }
    } else {
      _msg(errorMessage(res, "Save failed"));
    }
  }

  Future<void> removeNote(Note n) async {
    final confirm = await _confirmAction(
      "Confirm Delete",
      "Are you sure you want to delete this grade record?",
    );
    if (!confirm) return;

    final res = await http.delete(Uri.parse("$baseUrl/notes/${n.id}"));
    if (res.statusCode == 200) {
      if (selectedStudent != null) {
        await loadNotes(selectedStudent!.id!);
      }
    } else {
      _msg(errorMessage(res, "Delete failed"));
    }
  }

  Future<void> openNoteForm([Note? existing]) async {
    if (selectedStudent == null) {
      _msg("Select student first");
      return;
    }
    Matiere? selectedMat =
        existing?.matiere ?? (matieres.isNotEmpty ? matieres.first : null);
    final tp1Ctrl =
        TextEditingController(text: existing?.tp1.toString() ?? "10.0");
    final tp2Ctrl =
        TextEditingController(text: existing?.tp2.toString() ?? "10.0");
    final dsCtrl =
        TextEditingController(text: existing?.ds.toString() ?? "10.0");
    final examenCtrl =
        TextEditingController(text: existing?.examen.toString() ?? "10.0");
    final isNew = existing == null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isNew ? "Add Note" : "Edit Note"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InputDecorator(
                  decoration: const InputDecoration(labelText: "Subject"),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Matiere>(
                      isDense: true,
                      isExpanded: true,
                      value: selectedMat,
                      items: matieres
                          .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text("${m.codMat} - ${m.intMat}",
                                  overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (m) => setDialogState(() => selectedMat = m),
                    ),
                  ),
                ),
                if (Note.usesTp(selectedMat))
                  TextField(
                      controller: tp1Ctrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: "TP1 (0-20) *", hintText: "Required")),
                if (Note.usesTp(selectedMat))
                  TextField(
                      controller: tp2Ctrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: "TP2 (0-20) *", hintText: "Required")),
                if (Note.usesExam(selectedMat))
                  TextField(
                      controller: dsCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: "DS 40% (0-20) *", hintText: "Required")),
                if (Note.usesExam(selectedMat))
                  TextField(
                      controller: examenCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: "Examen 60% (0-20) *",
                          hintText: "Required")),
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

    if (ok == true && selectedMat != null) {
      // Grades that do not apply to this subject type keep their old value.
      final useTp = Note.usesTp(selectedMat);
      final useExam = Note.usesExam(selectedMat);
      double? grade(bool used, TextEditingController c, double? old) =>
          used ? double.tryParse(c.text.trim()) : old ?? 0;
      final tp1 = grade(useTp, tp1Ctrl, existing?.tp1);
      final tp2 = grade(useTp, tp2Ctrl, existing?.tp2);
      final ds = grade(useExam, dsCtrl, existing?.ds);
      final ex = grade(useExam, examenCtrl, existing?.examen);

      if (tp1 == null ||
          tp2 == null ||
          ds == null ||
          ex == null ||
          tp1 < 0 ||
          tp1 > 20 ||
          tp2 < 0 ||
          tp2 > 20 ||
          ds < 0 ||
          ds > 20 ||
          ex < 0 ||
          ex > 20) {
        _msg("All grade values must be valid numbers between 0 and 20");
        return;
      }

      final confirm = await _confirmAction(
        isNew ? "Confirm Add" : "Confirm Modification",
        isNew
            ? "Are you sure you want to add these grades for ${selectedMat!.codMat}?"
            : "Are you sure you want to modify these grades for ${selectedMat!.codMat}?",
      );
      if (!confirm) return;

      final n =
          Note(id: existing?.id, tp1: 0, tp2: 0, ds: 0, examen: 0, moyenne: 0);
      n.matiere = selectedMat;
      n.tp1 = tp1;
      n.tp2 = tp2;
      n.ds = ds;
      n.examen = ex;
      n.moyenne = n.computedMoyenne;
      n.etudiant = selectedStudent;
      await guard(() => saveNote(n));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage Notes (DS 40% & Examen 60%)")),
      floatingActionButton: selectedStudent == null
          ? null
          : FloatingActionButton(
              onPressed: () => openNoteForm(),
              child: const Icon(Icons.add),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text("Class: "),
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
                      const Text("Student: "),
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
                  const Divider(),
                  Expanded(
                    child: notes.isEmpty
                        ? const Center(
                            child: Text("No notes recorded for this student"))
                        : ListView.separated(
                            itemCount: notes.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (_, i) {
                              final nt = notes[i];
                              return ListTile(
                                title: Text(
                                    "Subject: ${nt.matiere?.intMat ?? nt.matiere?.codMat}"),
                                subtitle: Text("${[
                                  if (Note.usesTp(nt.matiere))
                                    "TP1: ${nt.tp1} | TP2: ${nt.tp2}",
                                  if (Note.usesExam(nt.matiere))
                                    "DS: ${nt.ds} | Examen: ${nt.examen}"
                                ].join(" | ")}\nMoyenne: ${nt.moyenne} / 20"),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => openNoteForm(nt)),
                                    IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red),
                                        onPressed: () =>
                                            guard(() => removeNote(nt))),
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
