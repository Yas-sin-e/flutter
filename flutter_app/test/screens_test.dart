import 'dart:convert';

import 'package:auth/absence_screen.dart';
import 'package:auth/absence_summary_screen.dart';
import 'package:auth/class_averages_screen.dart';
import 'package:auth/groups_screen.dart';
import 'package:auth/login.dart';
import 'package:auth/note.dart';
import 'package:auth/note_screen.dart';
import 'package:auth/note_summary_screen.dart';
import 'package:auth/matiere.dart';
import 'package:auth/register.dart';
import 'package:auth/students_screen.dart';
import 'package:auth/subject_screen.dart';
import 'package:auth/top_modules_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final dept = {
  "codDept": 1,
  "nomDept": "DSI - Development Systems & Information"
};
final rsi = {"codDept": 2, "nomDept": "RSI - Networks & Systems"};
final classe = {
  "codClass": 1,
  "nomClass": "DSI31",
  "nbreEtud": 2,
  "departement": dept
};
Map<String, dynamic> etud(int id, String nom) => {
      "id": id,
      "nom": nom,
      "prenom": "Mohamed",
      "dateNais": "2002-05-01",
      "classe": classe
    };
final mat = {
  "codMat": "BD",
  "intMat": "Bases de Données Avancées",
  "description": "SQL",
  "coef": 2.0,
  "type": "COURS"
};
final List<http.Request> sent = [];

Future<http.Response> server(http.Request r) async {
  Object body = {};
  final p = r.url.path;
  if (r.method != "GET") {
    sent.add(r);
    if (r.method == "DELETE") {
      return http.Response('{"message":"Still used"}', 409);
    }
  } else if (p == "/departements") {
    body = [dept, rsi];
  } else if (p == "/classes") {
    body = [classe];
  } else if (p == "/matieres") {
    body = [
      mat,
      {...mat, "codMat": "AFCP", "intMat": "Atelier", "type": "ATELIER"},
      {...mat, "codMat": "ANG", "intMat": "Anglais"}
    ];
  } else if (p.startsWith("/etudiants")) {
    body = [etud(1, "Ben Yassine"), etud(2, "Trabelsi")];
  } else if (p.startsWith("/absences/summary")) {
    body = [
      {"codMat": "BD", "totalNha": 3.0}
    ];
  } else if (p == "/absences/etudiant/2") {
    body = [];
  } else if (p == "/absences/top-modules") {
    body = [
      ["Sécurité Informatique", 4.5]
    ];
  } else if (p.startsWith("/notes/moyennes/classe")) {
    body = [
      ["Ben Yassine", "Mohamed", 15.52],
      ["Trabelsi", "Amine", null]
    ];
  } else if (p.startsWith("/absences")) {
    body = [
      {
        "id": 7,
        "dateA": "2026-11-03",
        "nha": 1.5,
        "etudiant": etud(1, "Ben Yassine"),
        "matiere": mat
      }
    ];
  } else if (p.startsWith("/classmats")) {
    body = [
      {
        "coef": 3.0,
        "matiere": {...mat, "codMat": "AFCP"}
      },
      {"coef": 1.0, "matiere": mat}
    ];
  } else if (p.startsWith("/notes")) {
    body = [
      {
        "id": 8,
        "tp1": 12.0,
        "tp2": 14.0,
        "ds": 13.0,
        "examen": 13.5,
        "moyenne": 13.3,
        "etudiant": etud(1, "Ben Yassine"),
        "matiere": mat
      },
      {
        "id": 9,
        "tp1": 15.0,
        "tp2": 16.0,
        "ds": 0.0,
        "examen": 0.0,
        "moyenne": 15.5,
        "etudiant": etud(1, "Ben Yassine"),
        "matiere": {
          ...mat,
          "codMat": "AFCP",
          "intMat": "Atelier",
          "type": "ATELIER"
        }
      }
    ];
  }
  return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
      headers: {"content-type": "application/json"});
}

void screenTest(
    String name, Widget screen, Future<void> Function(WidgetTester) body) {
  for (final size in const [Size(360, 740), Size(1280, 800)]) {
    testWidgets("$name ${size.width.toInt()}px", (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      sent.clear();
      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(home: screen));
        await tester.pumpAndSettle();
        await body(tester);
      }, () => MockClient(server));
    });
  }
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> saveAndConfirm(WidgetTester t) async {
  await tap(t, find.text("Save"));
  await tap(t, find.text("Confirm"));
}

void main() {
  screenTest("edit absence (dropdown crash)", const AbsenceScreen(), (t) async {
    await tap(t, find.byIcon(Icons.edit));
    expect(find.text("Edit Absence"), findsOneWidget);
    await saveAndConfirm(t);
    expect(sent.single.method, "PUT");
    expect(sent.single.url.path, "/absences/7");
    expect(jsonDecode(sent.single.body)["etudiant"]["id"], 1);
  });
  screenTest("absences of the chosen student", const AbsenceScreen(),
      (t) async {
    expect(find.textContaining("Date: 2026-11-03"), findsOneWidget);
    expect(find.text("All subjects"), findsNothing);
    await tap(t, find.text("Ben Yassine Mohamed").first);
    await tap(t, find.text("Trabelsi Mohamed").last);
    expect(find.textContaining("Date: 2026-11-03"), findsNothing);
  });
  screenTest("Q1 class averages", const ClassAveragesScreen(), (t) async {
    await tap(t, find.text("Choisir une classe").first);
    await tap(t, find.text("DSI31").last);
    expect(find.textContaining("Département : DSI"), findsOneWidget);
    for (final h in [" Nom", " Prenom", " Moyenne", " 15.52", " -"]) {
      expect(find.text(h), findsOneWidget);
    }
  });
  screenTest("Q2 top modules", const TopModulesScreen(), (t) async {
    expect(find.text("Sécurité Informatique"), findsOneWidget);
    expect(find.text("4.5 h"), findsOneWidget);
  });
  screenTest("update student counts", const GroupsScreen(), (t) async {
    expect(find.textContaining("Largest Student Count: DSI31"), findsOneWidget);
    await tap(t, find.text("Update student counts"));
    expect(sent.single.url.path, "/classes/update-counts");
    expect(find.text("Student counts updated!"), findsOneWidget);
  });
  screenTest("add absence", const AbsenceScreen(), (t) async {
    await tap(t, find.text("Add Absence"));
    await saveAndConfirm(t);
    expect(sent.single.method, "POST");
  });
  screenTest("department filters classes", const AbsenceScreen(), (t) async {
    await tap(t, find.text("DSI - Development Systems & Information").first);
    await tap(t, find.text("RSI - Networks & Systems").last);
    expect(find.text("DSI31"), findsNothing);
    expect(find.text("Add Absence"), findsNothing);
  });
  screenTest("delete absence shows server reason", const AbsenceScreen(),
      (t) async {
    await tap(t, find.byIcon(Icons.delete));
    await tap(t, find.text("Confirm"));
    expect(find.text("Still used"), findsOneWidget);
  });
  screenTest("absence summary", const AbsenceSummaryScreen(), (t) async {
    expect(find.text("3.0 hrs"), findsOneWidget);
    await tap(t, find.text("Ben Yassine Mohamed").first);
    await tap(t, find.text("Trabelsi Mohamed").last);
    expect(find.textContaining("Student: Trabelsi"), findsOneWidget);
  });
  screenTest("edit note", const NoteScreen(), (t) async {
    expect(find.textContaining("Moyenne: 13.3"), findsOneWidget);
    await tap(t, find.byIcon(Icons.edit).first);
    await saveAndConfirm(t);
    expect(sent.single.url.path, "/notes/8");
  });
  screenTest(
      "note summary uses the class coefficients", const NoteSummaryScreen(),
      (t) async {
    // Whiteboard: AFCP (15, 16) coef 3, course (13, 13.5) coef 1
    // (3 x 15.5 + 1 x 13.3) / 4 = 14.95
    expect(find.textContaining("14.95 / 20"), findsOneWidget);
    expect(find.text("-"), findsNWidgets(4));
    expect(find.textContaining("Class: DSI31 | Dept: DSI"), findsOneWidget);
  });
  screenTest("note form shows only the grades of the type", const NoteScreen(),
      (t) async {
    await tap(t, find.byIcon(Icons.edit).first);
    expect(find.text("TP1 (0-20) *"), findsNothing);
    expect(find.text("DS 40% (0-20) *"), findsOneWidget);
    await tap(t, find.text("Cancel"));
    await tap(t, find.byIcon(Icons.edit).last);
    expect(find.text("TP1 (0-20) *"), findsOneWidget);
    expect(find.text("DS 40% (0-20) *"), findsNothing);
    await saveAndConfirm(t);
    expect(jsonDecode(sent.single.body)["moyenne"], 15.5);
  });
  screenTest("edit group keeps department", const GroupsScreen(), (t) async {
    await tap(t, find.byIcon(Icons.edit));
    await saveAndConfirm(t);
    expect(jsonDecode(sent.single.body)["departement"]["codDept"], 1);
  });
  screenTest("edit student", const StudentsScreen(), (t) async {
    await tap(t, find.byIcon(Icons.edit).first);
    await saveAndConfirm(t);
    expect(sent.single.url.path, "/etudiants/1");
    expect(jsonDecode(sent.single.body)["dateNais"], "2002-05-01");
  });
  screenTest("edit subject", const SubjectScreen(), (t) async {
    expect(find.textContaining("Données"), findsOneWidget);
    await tap(t, find.byIcon(Icons.edit).first);
    await saveAndConfirm(t);
    expect(sent.single.url.path, "/matieres/BD");
  });
  screenTest("login validation", const Login(), (t) async {
    await tap(t, find.byIcon(Icons.arrow_forward));
    expect(find.text("Email is empty"), findsOneWidget);
  });
  screenTest("register validation", const Register(), (t) async {
    await tap(t, find.byIcon(Icons.arrow_forward));
    expect(find.text("Email is empty"), findsOneWidget);
  });
  test("averages match the backend", () {
    for (final e in {"COURS": 13.0, "ATELIER": 15.0, "MIXTE": 13.8}.entries) {
      final n = Note(
          tp1: 10,
          tp2: 20,
          ds: 10,
          examen: 15,
          moyenne: 0,
          matiere:
              Matiere(codMat: "X", intMat: "", description: "", type: e.key));
      expect(n.computedMoyenne, e.value);
    }
  });
}
