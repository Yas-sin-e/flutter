import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'safe_state.dart';
import 'matiere.dart';

class SubjectScreen extends StatefulWidget {
  const SubjectScreen({super.key});

  @override
  State<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends State<SubjectScreen> with SafeState {
  List<Matiere> matieres = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadMatieres();
  }

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> loadMatieres() async {
    setState(() => loading = true);
    try {
      final res = await http.get(Uri.parse("$baseUrl/matieres"));
      if (res.statusCode == 200) {
        final List data = decodeBody(res);
        matieres = data.map((e) => Matiere.fromMap(e)).toList();
      }
    } catch (e) {
      _msg("Server unreachable");
    }
    setState(() => loading = false);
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

  Future<void> saveMatiere(Matiere m, bool isNew) async {
    final uri = Uri.parse(
        isNew ? "$baseUrl/matieres" : "$baseUrl/matieres/${m.codMat}");
    final headers = {'Content-Type': 'application/json'};
    final body = json.encode(m.toMap());
    final res = isNew
        ? await http.post(uri, headers: headers, body: body)
        : await http.put(uri, headers: headers, body: body);
    if (res.statusCode == 200 || res.statusCode == 201) {
      await loadMatieres();
    } else {
      _msg(errorMessage(res, "Save failed"));
    }
  }

  Future<void> deleteMatiere(Matiere m) async {
    final confirm = await _confirmAction(
      "Confirm Delete",
      "Are you sure you want to delete subject '${m.codMat} - ${m.intMat}'?",
    );
    if (!confirm) return;

    final uri = Uri.parse("$baseUrl/matieres/${m.codMat}");
    final res = await http.delete(uri);
    if (res.statusCode == 200) {
      await loadMatieres();
    } else {
      _msg(errorMessage(res, "Delete failed"));
    }
  }

  Future<void> openSubjectForm([Matiere? existing]) async {
    final codMatCtrl = TextEditingController(text: existing?.codMat ?? "");
    final intMatCtrl = TextEditingController(text: existing?.intMat ?? "");
    final descCtrl = TextEditingController(text: existing?.description ?? "");
    final coefCtrl =
        TextEditingController(text: existing?.coef.toString() ?? "2.0");
    String selectedType = existing?.type ?? "COURS";
    final isNew = existing == null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isNew ? "New Subject" : "Edit Subject"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codMatCtrl,
                  enabled: isNew,
                  decoration: const InputDecoration(
                    labelText: "Subject Code (e.g. MATH) *",
                    hintText: "Required",
                  ),
                ),
                TextField(
                  controller: intMatCtrl,
                  decoration: const InputDecoration(
                    labelText: "Subject Name *",
                    hintText: "Required",
                  ),
                ),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: "Description *",
                    hintText: "Required",
                  ),
                ),
                TextField(
                  controller: coefCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: "Coefficient (e.g. 2.0, 3.0) *",
                    hintText: "Required numeric value",
                  ),
                ),
                const SizedBox(height: 15),
                InputDecorator(
                  decoration: const InputDecoration(labelText: "Subject Type"),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isDense: true,
                      isExpanded: true,
                      value: selectedType,
                      items: const [
                        DropdownMenuItem(
                            value: "COURS",
                            child: Text("Cours (DS 40% & Examen 60%)")),
                        DropdownMenuItem(
                            value: "ATELIER",
                            child: Text("Atelier (TP1 & TP2 only)")),
                        DropdownMenuItem(
                            value: "MIXTE",
                            child: Text("Cours + Atelier (Mixte)")),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedType = val);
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
      final codeStr = codMatCtrl.text.trim().toUpperCase();
      final nameStr = intMatCtrl.text.trim();
      final descStr = descCtrl.text.trim();
      final coefStr = coefCtrl.text.trim();
      final coefVal = double.tryParse(coefStr);

      if (codeStr.isEmpty ||
          nameStr.isEmpty ||
          descStr.isEmpty ||
          coefStr.isEmpty) {
        _msg(
            "Please fill in all required fields (Code, Name, Description, Coefficient)");
        return;
      }
      if (coefVal == null || coefVal <= 0) {
        _msg("Please enter a valid positive coefficient");
        return;
      }

      final confirm = await _confirmAction(
        isNew ? "Confirm Add" : "Confirm Modification",
        isNew
            ? "Are you sure you want to add subject '$codeStr' with coefficient $coefVal?"
            : "Are you sure you want to modify subject '$codeStr' (Coefficient: $coefVal)?",
      );
      if (!confirm) return;

      final m = Matiere(
        codMat: codeStr,
        intMat: nameStr,
        description: descStr,
        coef: coefVal,
        type: selectedType,
      );
      await guard(() => saveMatiere(m, isNew));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage Subjects (Matières)")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => openSubjectForm(),
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView.separated(
                itemCount: matieres.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (_, i) {
                  final m = matieres[i];
                  return Card(
                    elevation: 2,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: m.type == "ATELIER"
                            ? Colors.orange
                            : m.type == "MIXTE"
                                ? Colors.purple
                                : const Color(0xFF2E7D32),
                        child: Icon(
                            m.type == "ATELIER"
                                ? Icons.science
                                : m.type == "MIXTE"
                                    ? Icons.all_inclusive
                                    : Icons.book,
                            color: Colors.white),
                      ),
                      title: Text("${m.codMat} - ${m.intMat}",
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          "${m.description}\nCoefficient: ${m.coef} | Type: ${m.type}"),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => openSubjectForm(m),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => guard(() => deleteMatiere(m)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
