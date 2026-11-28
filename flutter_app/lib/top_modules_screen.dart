import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'safe_state.dart';

// Question 2
class TopModulesScreen extends StatefulWidget {
  const TopModulesScreen({super.key});

  @override
  State<TopModulesScreen> createState() => _TopModulesScreenState();
}

class _TopModulesScreenState extends State<TopModulesScreen> with SafeState {
  List modules = [];

  @override
  void initState() {
    super.initState();
    guard(load);
  }

  Future<void> load() async {
    final res = await http.get(Uri.parse("$baseUrl/absences/top-modules"));
    if (res.statusCode == 200) {
      setState(() => modules = decodeBody(res));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(" les top 3 modules ")),
      body: ListView(
        children: [
          for (var m in modules)
            ListTile(
              title: Text(m[0]),
              trailing: Text("${m[1].toStringAsFixed(1)} h"),
            ),
        ],
      ),
    );
  }
}
