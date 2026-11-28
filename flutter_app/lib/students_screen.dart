import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'classe.dart';
import 'config.dart';
import 'safe_state.dart';
import 'etudiant.dart';

/// Manage students of the class selected in the DropdownButton.
class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> with SafeState {
  List<Classe> classes = [];
  Classe? selected; // initially the first class
  List<Etudiant> students = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadClasses();
  }

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> loadClasses() async {
    try {
      final res = await http.get(Uri.parse("$baseUrl/classes"));
      if (res.statusCode == 200) {
        final List data = decodeBody(res);
        classes = data.map((e) => Classe.fromMap(e)).toList();
        if (classes.isNotEmpty) {
          selected = classes.first; // class selected at start
          await loadStudents();
        }
      }
    } catch (e) {
      _msg("Server unreachable");
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> loadStudents() async {
    if (selected == null) return;
    final codClass = selected!.codClass;
    final res =
        await http.get(Uri.parse("$baseUrl/etudiants/classe/$codClass"));
    if (selected?.codClass != codClass) return;
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      if (mounted) {
        setState(
            () => students = data.map((e) => Etudiant.fromMap(e)).toList());
      }
    }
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

  Future<void> save(Etudiant e) async {
    final isNew = e.id == null;
    final uri =
        Uri.parse(isNew ? "$baseUrl/etudiants" : "$baseUrl/etudiants/${e.id}");
    final headers = {'Content-Type': 'application/json'};
    final body = json.encode(e.toMap());
    final res = isNew
        ? await http.post(uri, headers: headers, body: body)
        : await http.put(uri, headers: headers, body: body);
    if (res.statusCode == 200 || res.statusCode == 201) {
      await loadStudents();
    } else {
      _msg(errorMessage(res, "Save failed"));
    }
  }

  Future<void> remove(Etudiant e) async {
    final confirm = await _confirmAction(
      "Confirm Delete",
      "Are you sure you want to delete student '${e.nom} ${e.prenom}'?",
    );
    if (!confirm) return;

    final res = await http.delete(Uri.parse("$baseUrl/etudiants/${e.id}"));
    if (res.statusCode == 200) {
      await loadStudents();
    } else {
      _msg(errorMessage(res, "Delete failed"));
    }
  }

  Future<void> openForm([Etudiant? existing]) async {
    final nom = TextEditingController(text: existing?.nom ?? "");
    final prenom = TextEditingController(text: existing?.prenom ?? "");
    String? initialDate = existing?.dateNais;
    if (initialDate != null && initialDate.length > 10) {
      initialDate = initialDate.substring(0, 10);
    }
    final date = TextEditingController(text: initialDate ?? "");
    final isNew = existing == null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isNew ? "New student" : "Edit student"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nom,
                    decoration: const InputDecoration(
                      labelText: "Last name *",
                      hintText: "Required",
                    )),
                TextField(
                    controller: prenom,
                    decoration: const InputDecoration(
                      labelText: "First name *",
                      hintText: "Required",
                    )),
                TextField(
                  controller: date,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: "Birth date (yyyy-MM-dd) *",
                    hintText: "Required",
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today,
                          color: Colors.purple),
                      onPressed: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.tryParse(date.text) ??
                              DateTime(2000, 1, 1),
                          firstDate: DateTime(1950),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          String formatted =
                              "${picked.year.toString().padLeft(4, '0')}-"
                              "${picked.month.toString().padLeft(2, '0')}-"
                              "${picked.day.toString().padLeft(2, '0')}";
                          setDialogState(() {
                            date.text = formatted;
                          });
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

    if (ok == true) {
      final nomStr = nom.text.trim();
      final prenomStr = prenom.text.trim();
      final dateStr = date.text.trim();

      if (nomStr.isEmpty || prenomStr.isEmpty || dateStr.isEmpty) {
        _msg(
            "Please fill in all required fields (Last name, First name, Birth date)");
        return;
      }

      final confirm = await _confirmAction(
        isNew ? "Confirm Add" : "Confirm Modification",
        isNew
            ? "Are you sure you want to add student '$nomStr $prenomStr'?"
            : "Are you sure you want to modify student '$nomStr $prenomStr'?",
      );
      if (!confirm) return;

      final e = Etudiant(id: existing?.id, nom: "", prenom: "");
      e.nom = nomStr;
      e.prenom = prenomStr;
      e.dateNais = dateStr;
      e.classe = selected; // student belongs to the selected class
      await guard(() => save(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage students")),
      floatingActionButton: selected == null
          ? null
          : FloatingActionButton(
              onPressed: () => openForm(),
              child: const Icon(Icons.add),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text("Classe : ",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 12),
                      DropdownButton<Classe>(
                        value: selected,
                        hint: const Text("Code Classe"),
                        items: classes
                            .map((c) => DropdownMenuItem<Classe>(
                                  value: c,
                                  child: Text(c.nomClass),
                                ))
                            .toList(),
                        onChanged: (c) async {
                          setState(() => selected = c);
                          await guard(loadStudents);
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: students.isEmpty
                      ? const Center(child: Text("No students in this class"))
                      : ListView.separated(
                          itemCount: students.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final s = students[i];
                            return ListTile(
                              leading: const Icon(Icons.person),
                              title: Text("${s.nom} ${s.prenom}"),
                              subtitle: Text(s.dateNais ?? ""),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () => openForm(s)),
                                  IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () => guard(() => remove(s))),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
