import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'classe.dart';
import 'config.dart';
import 'departement.dart';
import 'safe_state.dart';

/// Manage groups (classes): list, add, edit, delete, top class display, and student count sync.
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> with SafeState {
  List<Classe> classes = [];
  List<Departement> departements = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Classe? get largestClass {
    if (classes.isEmpty) return null;
    return classes.reduce((a, b) => a.nbreEtud >= b.nbreEtud ? a : b);
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final res = await http.get(Uri.parse("$baseUrl/classes"));
      if (res.statusCode == 200) {
        final List data = decodeBody(res);
        classes = data.map((e) => Classe.fromMap(e)).toList();
      }
      final deptRes = await http.get(Uri.parse("$baseUrl/departements"));
      if (deptRes.statusCode == 200) {
        final List data = decodeBody(deptRes);
        departements = data.map((e) => Departement.fromMap(e)).toList();
      }
    } catch (e) {
      _msg("Server unreachable");
    }
    if (mounted) setState(() => loading = false);
  }

  /// Asks the backend to recompute and store the student counts.
  Future<void> updateCounts() async {
    final res = await http.put(Uri.parse("$baseUrl/classes/update-counts"));
    if (res.statusCode == 200) {
      await load();
      _msg("Student counts updated!");
    } else {
      _msg(errorMessage(res, "Update failed"));
    }
  }

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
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

  Future<void> save(Classe c) async {
    final isNew = c.codClass == null;
    final uri = Uri.parse(
        isNew ? "$baseUrl/classes" : "$baseUrl/classes/${c.codClass}");
    final headers = {'Content-Type': 'application/json'};
    final body = json.encode(c.toMap());
    final res = isNew
        ? await http.post(uri, headers: headers, body: body)
        : await http.put(uri, headers: headers, body: body);
    if (res.statusCode == 200 || res.statusCode == 201) {
      await load();
    } else {
      _msg(errorMessage(res, "Save failed"));
    }
  }

  Future<void> remove(Classe c) async {
    final confirm = await _confirmAction(
      "Confirm Delete",
      "Are you sure you want to delete class '${c.nomClass}'?",
    );
    if (!confirm) return;

    final res = await http.delete(Uri.parse("$baseUrl/classes/${c.codClass}"));
    if (res.statusCode == 200) {
      await load();
    } else {
      _msg(errorMessage(res, "Delete failed"));
    }
  }

  Future<void> openForm([Classe? existing]) async {
    final ctrl = TextEditingController(text: existing?.nomClass ?? "");
    final isNew = existing == null;
    Departement? dept = existing?.departement;
    if (isNew && departements.isNotEmpty) dept = departements.first;
    if (!departements.contains(dept)) dept = null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isNew ? "New group" : "Edit group"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: "Class name (e.g. DSI31)",
              hintText: "Field required",
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Departement>(
            initialValue: dept,
            isExpanded: true,
            decoration: const InputDecoration(labelText: "Department"),
            items: departements
                .map((d) => DropdownMenuItem(
                    value: d,
                    child: Text(d.nomDept, overflow: TextOverflow.ellipsis)))
                .toList(),
            onChanged: (d) => dept = d,
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel")),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Save")),
        ],
      ),
    );

    if (ok == true) {
      final text = ctrl.text.trim();
      if (text.isEmpty) {
        _msg("Please fill in the class name");
        return;
      }

      final confirm = await _confirmAction(
        isNew ? "Confirm Add" : "Confirm Modification",
        isNew
            ? "Are you sure you want to add class '$text'?"
            : "Are you sure you want to modify class '$text'?",
      );
      if (!confirm) return;

      final c = Classe(
          codClass: existing?.codClass, nomClass: text, departement: dept);
      await guard(() => save(c));
    }
  }

  @override
  Widget build(BuildContext context) {
    final topClass = largestClass;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage groups"),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: "Update Student Counts",
            onPressed: () => guard(updateCounts),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => openForm(),
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: Column(
                children: [
                  // Top class card (Largest number of students)
                  if (topClass != null && topClass.nbreEtud > 0)
                    Card(
                      color: Colors.blue.shade50,
                      elevation: 3,
                      margin: const EdgeInsets.all(12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Colors.amber,
                          child: Icon(Icons.emoji_events, color: Colors.white),
                        ),
                        title: Text(
                          "Class with Largest Student Count: ${topClass.nomClass}",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        subtitle: Text(
                          "Total Students: ${topClass.nbreEtud}",
                          style: const TextStyle(
                              color: Colors.blueGrey,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.sync),
                        label: const Text("Update student counts"),
                        onPressed: () => guard(updateCounts),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Wrap(
                      spacing: 16,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text("All Classes List",
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        Text("Student Counts",
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: classes.isEmpty
                        ? const Center(child: Text("No classes available"))
                        : ListView.separated(
                            itemCount: classes.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final c = classes[i];
                              final isTop = topClass?.codClass == c.codClass &&
                                  c.nbreEtud > 0;
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isTop
                                      ? Colors.amber
                                      : Colors.indigo.shade100,
                                  child: Icon(
                                    isTop ? Icons.star : Icons.group,
                                    color: isTop ? Colors.white : Colors.indigo,
                                  ),
                                ),
                                title: Text(c.nomClass,
                                    style: TextStyle(
                                        fontWeight: isTop
                                            ? FontWeight.bold
                                            : FontWeight.normal)),
                                subtitle: Text(
                                  "${c.nbreEtud} student(s)${c.departement == null ? '' : ' - ${c.departement!.nomDept}'}",
                                  style: TextStyle(
                                      color: isTop
                                          ? Colors.orange.shade800
                                          : Colors.grey.shade700,
                                      fontWeight: isTop
                                          ? FontWeight.bold
                                          : FontWeight.normal),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => openForm(c)),
                                    IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red),
                                        onPressed: () =>
                                            guard(() => remove(c))),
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
