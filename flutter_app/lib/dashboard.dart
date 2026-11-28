import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'absence_screen.dart';
import 'absence_summary_screen.dart';
import 'class_averages_screen.dart';
import 'groups_screen.dart';
import 'login.dart';
import 'note_screen.dart';
import 'note_summary_screen.dart';
import 'students_screen.dart';
import 'subject_screen.dart';
import 'top_modules_screen.dart';
import 'user.dart';

class Dashboard extends StatelessWidget {
  final User? user;
  const Dashboard({super.key, this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ISETN Academic Manager"),
        backgroundColor: const Color(0xFF0F4C75),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.purple),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.school, color: Colors.orange, size: 36),
                  ),
                  const SizedBox(height: 12),
                  const Text("Department: TI",
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                  Text(user?.email ?? "admin@isetn.tn",
                      style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.group, color: Colors.deepOrange),
              title: const Text("Manage groups"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const GroupsScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.school, color: Colors.deepOrange),
              title: const Text("Manage students"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const StudentsScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.book, color: Colors.deepOrange),
              title: const Text("Manage Subjects"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SubjectScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.event_busy, color: Colors.deepOrange),
              title: const Text("Manage Absences"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AbsenceScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart, color: Colors.deepOrange),
              title: const Text("Absences Summary & Curve"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AbsenceSummaryScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.grade, color: Colors.deepOrange),
              title: const Text("Manage Notes"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const NoteScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.trending_up, color: Colors.deepOrange),
              title: const Text("Notes Summary & Curve"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NoteSummaryScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.leaderboard, color: Colors.deepOrange),
              title: const Text("Moyennes par classe"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ClassAveragesScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.warning, color: Colors.deepOrange),
              title: const Text("Top  modules (absences)"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TopModulesScreen()));
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.deepOrange),
              title: const Text("Close"),
              onTap: () => SystemNavigator.pop(),
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.deepOrange),
              title: const Text("Logout"),
              onTap: () => Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const Login()),
                  (route) => false),
            ),
          ],
        ),
      ),
      body: Container(
        width: double.infinity,
        color: const Color(0xFFE8A5DE),
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [
            Text("ISETN Academic Portal",
                style: GoogleFonts.pacifico(fontSize: 42, color: Colors.white)),
            const SizedBox(height: 20),
            const Text(
              "Manage Departments, Classes, Students, Absences & Notes",
              style: TextStyle(fontSize: 18, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
