import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'classe.dart';
import 'config.dart';
import 'safe_state.dart';

// Question 1
class ClassAveragesScreen extends StatefulWidget {
  const ClassAveragesScreen({super.key});

  @override
  State<ClassAveragesScreen> createState() => _ClassAveragesScreenState();
}

class _ClassAveragesScreenState extends State<ClassAveragesScreen>
    with SafeState {
  List<Classe> classes = [];
  Classe? selected;
  List rows = [];

  @override
  void initState() {
    super.initState();
    guard(loadClasses);
  }

  Future<void> loadClasses() async {
    final res = await http.get(Uri.parse("$baseUrl/classes"));
    if (res.statusCode == 200) {
      final List data = decodeBody(res);
      setState(() => classes = data.map((e) => Classe.fromMap(e)).toList());
    }
  }

  Future<void> loadAverages(Classe c) async {
    setState(() {
      selected = c;
      rows = [];
    });
    final res = await http
        .get(Uri.parse("$baseUrl/notes/moyennes/classe/${c.codClass}"));
    if (res.statusCode == 200 && selected == c) {
      setState(() => rows = decodeBody(res));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.now();
    final dept = selected?.departement?.nomDept.split(" - ").first ?? "";

    return Scaffold(
      appBar: AppBar(title: const Text("Moyennes par classe")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButton<Classe>(
            value: selected,
            hint: const Text("Choisir une classe"),
            items: classes
                .map((c) => DropdownMenuItem(value: c, child: Text(c.nomClass)))
                .toList(),
            onChanged: (c) => guard(() => loadAverages(c!)),
          ),
          Text("Classe : ${selected?.nomClass ?? ""}    Département : $dept"),
          Text("Date : ${d.day}-${d.month}-${d.year}",
              textAlign: TextAlign.right),
          const SizedBox(height: 16),
          Table(
            border: TableBorder.all(),
            children: [
              const TableRow(children: [
                Text(" Nom", style: TextStyle(fontWeight: FontWeight.bold)),
                Text(" Prenom", style: TextStyle(fontWeight: FontWeight.bold)),
                Text(" Moyenne", style: TextStyle(fontWeight: FontWeight.bold)),
              ]),
              for (var r in rows)
                TableRow(children: [
                  Text(" ${r[0]}"),
                  Text(" ${r[1]}"),
                  Text(" ${r[2] ?? "-"}"),
                ]),
            ],
          ),
        ],
      ),
    );
  }
}
